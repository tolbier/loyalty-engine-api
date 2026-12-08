defmodule LoyaltyEngineApi.DemoReceiverTest do
  use LoyaltyEngineApi.ConnCase, async: true

  @moduletag :http

  import LoyaltyEngine.PortDoubles, only: [stub_with_adapter: 1]

  alias LoyaltyEngine.Partners
  alias LoyaltyEngine.Partners.Adapters.Ecto.PartnerStore
  alias LoyaltyEngine.Webhooks
  alias LoyaltyEngine.Webhooks.Signature

  setup do
    stub_with_adapter(PartnerStore)
    {:ok, partner} = Partners.register(%{name: "Receiver Inc"})
    {:ok, endpoint} = Webhooks.fetch_endpoint(partner.public_id)
    %{partner: partner.public_id, secret: endpoint.secret}
  end

  defp body(id), do: Jason.encode!(%{id: id, type: "transaction.earned", data: %{}})

  defp deliver(ctx, id, opts \\ []) do
    body = body(id)
    secret = Keyword.get(opts, :secret, ctx.secret)
    headers = Signature.headers(secret, id, System.os_time(:second), body)

    headers
    |> Enum.reduce(build_conn(), fn {name, value}, conn -> put_req_header(conn, name, value) end)
    |> put_req_header("content-type", "application/json")
    |> post("/api/demo/webhook-receiver/#{ctx.partner}#{opts[:query]}", body)
  end

  defp received(partner) do
    conn = get(build_conn(), "/api/demo/webhook-receiver/#{partner}")
    assert conn.status == 200
    Jason.decode!(conn.resp_body)["data"]
  end

  test "[RM_8_5] accepts a delivery signed with the partner's secret and lists it", ctx do
    assert deliver(ctx, "evt_1").status == 204

    assert [
             %{
               "webhookId" => "evt_1",
               "eventType" => "transaction.earned",
               "verified" => true,
               "answeredWith" => 204,
               "receivedAt" => _at,
               "payload" => %{"id" => "evt_1"}
             }
           ] = received(ctx.partner)
  end

  test "[RM_8_5] rejects a delivery signed with another secret, and lists it as unverified",
       ctx do
    other = "whsec_" <> Base.encode64(:binary.copy(<<7>>, 32))
    assert deliver(ctx, "evt_1", secret: other).status == 401

    assert [%{"verified" => false, "answeredWith" => 401}] = received(ctx.partner)
  end

  test "[RM_8_5] fails a chosen number of times per event, then accepts it", ctx do
    query = "?fail=503&times=2"

    assert Enum.map(1..3, fn _try -> deliver(ctx, "evt_1", query: query).status end) ==
             [503, 503, 204]

    assert deliver(ctx, "evt_2", query: query).status == 503

    assert Enum.map(received(ctx.partner), &{&1["webhookId"], &1["answeredWith"]}) == [
             {"evt_2", 503},
             {"evt_1", 204},
             {"evt_1", 503},
             {"evt_1", 503}
           ]
  end

  test "[RM_8_5] fails every time without a number of times", ctx do
    assert Enum.map(1..2, fn _try -> deliver(ctx, "evt_1", query: "?fail=500").status end) ==
             [500, 500]
  end

  test "[RM_8_5] keeps each partner's deliveries apart, and rejects an unknown partner", ctx do
    {:ok, other} = Partners.register(%{name: "Other Receiver Inc"})
    assert deliver(ctx, "evt_1").status == 204

    assert received(other.public_id) == []

    unknown = Ecto.UUID.generate()
    assert deliver(%{ctx | partner: unknown}, "evt_1").status == 404
    assert get(build_conn(), "/api/demo/webhook-receiver/42").status == 404
  end
end
