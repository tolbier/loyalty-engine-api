defmodule LoyaltyEngine.WebhooksTest do
  use LoyaltyEngine.DataCase, async: true
  use Oban.Testing, repo: LoyaltyEngine.Infrastructure.Repo

  @moduletag :integration

  import LoyaltyEngine.PortDoubles, only: [stub_with_adapter: 1]
  import LoyaltyEngine.SqlConstraints

  alias LoyaltyEngine.Bridges.MovementWebhooks
  alias LoyaltyEngine.Infrastructure.Transaction
  alias LoyaltyEngine.Ledger
  alias LoyaltyEngine.Ledger.Adapters.Ecto.LedgerStore
  alias LoyaltyEngine.Ledger.Adapters.Ecto.WalletStore
  alias LoyaltyEngine.Members
  alias LoyaltyEngine.Members.Adapters.Ecto.MemberStore
  alias LoyaltyEngine.Members.Adapters.Swoosh.EnrolmentMailer
  alias LoyaltyEngine.Partners
  alias LoyaltyEngine.Partners.Adapters.Ecto.PartnerStore
  alias LoyaltyEngine.Webhooks
  alias LoyaltyEngine.Webhooks.Adapters.Ecto.EndpointStore
  alias LoyaltyEngine.Webhooks.Adapters.Ecto.EventStore
  alias LoyaltyEngine.Webhooks.Adapters.Oban.DeliveryWorker
  alias LoyaltyEngine.Webhooks.Adapters.Req.WebhookClient
  alias LoyaltyEngine.Webhooks.Attempt
  alias LoyaltyEngine.Webhooks.Endpoint
  alias LoyaltyEngine.Webhooks.Event
  alias LoyaltyEngine.Webhooks.Signature

  @url "https://partner.example.com/webhooks"

  setup do
    for adapter <- [
          MemberStore,
          PartnerStore,
          EnrolmentMailer,
          WalletStore,
          LedgerStore,
          MovementWebhooks,
          EndpointStore,
          EventStore,
          WebhookClient
        ],
        do: stub_with_adapter(adapter)

    partner = Partners.demo_partner_id()

    {:ok, enrolment} =
      Members.enrol(partner, %{customer_reference: "C-1", name: "Ada", email: "ada@example.com"})

    {:ok, %{entries: [wallet]}} = Ledger.list_wallets(partner, enrolment.member.public_id, %{})

    %{partner: partner, wallet: wallet.public_id, member: enrolment.member.public_id}
  end

  defp with_endpoint(%{partner: partner}) do
    {:ok, endpoint} = Webhooks.set_endpoint(partner, @url)
    %{endpoint: endpoint}
  end

  defp earn(ctx, key \\ "order-1", amount \\ 100) do
    Ledger.earn_points(ctx.partner, %{
      wallet_id: ctx.wallet,
      currency: "DEMO",
      amount: amount,
      idempotency_key: key
    })
  end

  defp events, do: Repo.all(from e in Event, order_by: e.id)
  defp attempts, do: Repo.all(from a in Attempt, order_by: a.number)

  describe "recording the events" do
    setup :with_endpoint

    test "[RM_8_2] a confirmed earn records one event and enqueues its delivery, once for a retried request",
         ctx do
      {:ok, transaction} = earn(ctx)
      assert {:ok, %{public_id: replayed}} = earn(ctx)
      assert replayed == transaction.public_id

      assert [%Event{type: :"transaction.earned", status: :pending} = event] = events()
      assert event.transaction_id == transaction.public_id
      assert event.partner_id == ctx.partner
      assert "evt_" <> _uuid = event.public_id
      assert [_job] = all_enqueued(worker: DeliveryWorker)
      assert_enqueued(worker: DeliveryWorker, args: %{event_id: event.id}, queue: :webhooks)
    end

    test "[RM_8_2] each movement notifies with the type of its kind", ctx do
      {:ok, _earn} = earn(ctx)

      {:ok, redemption} =
        Ledger.redeem_points(ctx.partner, %{
          wallet_id: ctx.wallet,
          currency: "DEMO",
          amount: 30,
          idempotency_key: "discount-1"
        })

      {:ok, _reversal} =
        Ledger.reverse_transaction(ctx.partner, %{
          transaction_id: redemption.public_id,
          reason: "refund",
          idempotency_key: "undo-1"
        })

      assert Enum.map(events(), & &1.type) ==
               [:"transaction.earned", :"transaction.redeemed", :"transaction.reversed"]

      assert length(all_enqueued(worker: DeliveryWorker)) == 3
    end

    test "[RM_8_2] the payload names the movement, its entries, and the member as the partner enrolled them",
         ctx do
      {:ok, transaction} = earn(ctx)
      [event] = events()

      assert %{
               "id" => event_id,
               "type" => "transaction.earned",
               "timestamp" => _time,
               "data" => %{
                 "id" => transaction_id,
                 "kind" => "earn",
                 "reverses" => nil,
                 "member" => %{"id" => member_id, "customerReference" => "C-1"},
                 "entries" => entries
               }
             } = Jason.decode!(event.payload)

      assert event_id == event.public_id
      assert transaction_id == transaction.public_id
      assert member_id == ctx.member
      assert entries |> Enum.map(& &1["amount"]) |> Enum.sort() == [-100, 100]
    end

    test "[RM_8_2] a rejected movement records and enqueues nothing", ctx do
      assert {:error, :insufficient_balance} =
               Ledger.redeem_points(ctx.partner, %{
                 wallet_id: ctx.wallet,
                 currency: "DEMO",
                 amount: 30,
                 idempotency_key: "discount-1"
               })

      assert events() == []
      refute_enqueued(worker: DeliveryWorker)
    end

    test "[RM_8_2] a movement rolled back with its transaction leaves no event or job", ctx do
      assert Transaction.run(fn ->
               {:ok, _transaction} = earn(ctx)
               {:error, :rolled_back}
             end) == {:error, :rolled_back}

      assert events() == []
      refute_enqueued(worker: DeliveryWorker)
    end
  end

  test "[RM_8_2] a partner without an enabled endpoint records nothing", ctx do
    {:ok, _transaction} = earn(ctx)

    {:ok, _endpoint} = Webhooks.set_endpoint(ctx.partner, @url)
    Repo.update_all(Endpoint, set: [enabled: false])
    {:ok, _transaction} = earn(ctx, "order-2")

    assert events() == []
    refute_enqueued(worker: DeliveryWorker)
  end

  describe "setting the endpoint" do
    test "[RM_8_2] stores the secret encrypted and rotates it when set again", %{partner: partner} do
      {:ok, first} = Webhooks.set_endpoint(partner, @url)
      {:ok, second} = Webhooks.set_endpoint(partner, @url <> "/v2")

      assert "whsec_" <> _key = first.secret
      assert second.secret != first.secret
      assert second.id == first.id
      assert Repo.get!(Endpoint, first.id).secret == second.secret

      %{rows: [[stored]]} = Repo.query!("SELECT secret FROM webhook_endpoints")
      refute stored =~ second.secret
    end

    test "[RM_8_2] accepts only an https URL of a known partner", %{partner: partner} do
      assert {:error, changeset} = Webhooks.set_endpoint(partner, "http://partner.example.com")
      assert errors_on(changeset) == %{url: ["must be an https URL"]}

      assert {:error, :partner_not_found} = Webhooks.set_endpoint("42", @url)

      assert {:error, changeset} = Webhooks.set_endpoint(Ecto.UUID.generate(), @url)
      assert %{partner_id: [_does_not_exist]} = errors_on(changeset)
      assert count("webhook_endpoints") == 0
    end
  end

  describe "delivering an event" do
    setup :with_endpoint

    setup ctx do
      {:ok, _transaction} = earn(ctx)
      [event] = events()
      %{event: event}
    end

    defp deliver(event, attempt \\ 1),
      do: perform_job(DeliveryWorker, %{event_id: event.id}, attempt: attempt)

    test "[RM_8_2] posts the stored payload, signed with the endpoint's secret, and marks it delivered",
         %{event: event, endpoint: endpoint} do
      test = self()

      Req.Test.stub(WebhookClient, fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        send(test, {:delivered, conn, body})
        Plug.Conn.send_resp(conn, 204, "")
      end)

      assert deliver(event) == :ok

      assert_received {:delivered, conn, body}
      assert conn.method == "POST"
      assert conn.host == "partner.example.com"
      assert conn.request_path == "/webhooks"
      assert body == event.payload
      assert Plug.Conn.get_req_header(conn, "webhook-id") == [event.public_id]
      assert Plug.Conn.get_req_header(conn, "content-type") == ["application/json"]

      [timestamp] = Plug.Conn.get_req_header(conn, "webhook-timestamp")
      assert abs(String.to_integer(timestamp) - System.os_time(:second)) < 5

      assert Plug.Conn.get_req_header(conn, "webhook-signature") ==
               [
                 Signature.sign(
                   endpoint.secret,
                   event.public_id,
                   String.to_integer(timestamp),
                   body
                 )
               ]

      assert [%Attempt{number: 1, status_code: 204, error: nil, url: @url}] = attempts()
      assert Repo.reload!(event).status == :delivered
    end

    test "[RM_8_2] records a failed answer and leaves the event pending for a retry",
         %{event: event} do
      Req.Test.stub(WebhookClient, &Plug.Conn.send_resp(&1, 500, "boom"))

      assert deliver(event) == {:error, {:status, 500}}

      assert [%Attempt{number: 1, status_code: 500, error: nil}] = attempts()
      assert Repo.reload!(event).status == :pending
    end

    test "[RM_8_2] records an attempt without a response, and marks the event failed after the last",
         %{event: event} do
      Req.Test.stub(WebhookClient, &Req.Test.transport_error(&1, :timeout))

      assert {:error, {:no_response, _message}} = deliver(event, 7)
      assert {:error, {:no_response, _message}} = deliver(event, 8)

      assert [%Attempt{number: 1, status_code: nil, error: error}, %Attempt{number: 2}] =
               attempts()

      assert error =~ "timeout"
      assert Repo.reload!(event).status == :failed
    end

    test "[RM_8_2] a delivered event is not posted again", %{event: event} do
      Req.Test.stub(WebhookClient, &Plug.Conn.send_resp(&1, 200, "ok"))
      assert deliver(event) == :ok

      Req.Test.stub(WebhookClient, fn _conn -> flunk("posted twice") end)
      assert deliver(event) == :ok
      assert length(attempts()) == 1
    end

    test "[RM_8_2] attempts are append-only", %{event: event} do
      Req.Test.stub(WebhookClient, &Plug.Conn.send_resp(&1, 200, "ok"))
      :ok = deliver(event)

      assert_raise Postgrex.Error, ~r/append-only/, fn ->
        Repo.update_all(Attempt, set: [status_code: 500])
      end
    end
  end

  test "[RM_8_2] retries 8 attempts in all, over about 28 hours" do
    assert DeliveryWorker.new(%{event_id: 1}).changes.max_attempts == 8

    waits = Enum.map(1..7, &DeliveryWorker.backoff(%Oban.Job{attempt: &1}))
    assert waits == [5, 300, 1_800, 7_200, 18_000, 36_000, 36_000]
    assert_in_delta Enum.sum(waits) / 3_600, 28, 0.5
  end
end
