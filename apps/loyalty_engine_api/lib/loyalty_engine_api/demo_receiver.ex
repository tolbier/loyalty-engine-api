defmodule LoyaltyEngineApi.DemoReceiver do
  @moduledoc """
  The demo receiver (step 8.5), standing in for a partner's server, so the
  demo shows the webhooks arriving without one. Every partner's endpoint
  points here until it sets its own (D62).

  `POST /api/demo/webhook-receiver/:partner_id` takes a delivery: it checks
  its signature with the partner's secret, as a partner does, and answers
  `204`, or `401` when it does not verify. `?fail=503` answers that status
  instead, and `&times=2` only for the first 2 arrivals of each event, so the
  demo shows retries and failed events. `GET` lists what it received, newest
  first, from `DemoReceiver.Inbox`.

  It is a plug of the endpoint, before the JSON:API content type check and
  the body parser, since it takes plain JSON and needs the body's exact bytes
  to check the signature. It is not part of the API and its description.
  """

  @behaviour Plug

  import Plug.Conn

  alias LoyaltyEngine.Webhooks
  alias LoyaltyEngineApi.DemoReceiver.Inbox

  @max_body 1_000_000

  @impl true
  @spec init(keyword()) :: keyword()
  def init(opts), do: opts

  @impl true
  @spec call(Plug.Conn.t(), keyword()) :: Plug.Conn.t()
  def call(%Plug.Conn{path_info: ["api", "demo", "webhook-receiver", partner_id]} = conn, _opts) do
    conn |> handle(partner_id) |> halt()
  end

  def call(conn, _opts), do: conn

  defp handle(%Plug.Conn{method: "POST"} = conn, partner_id) do
    case Webhooks.fetch_endpoint(partner_id) do
      {:ok, endpoint} -> receive_delivery(conn, endpoint)
      {:error, :partner_not_found} -> send_json(conn, 404, %{error: "unknown partner"})
    end
  end

  defp handle(%Plug.Conn{method: "GET"} = conn, partner_id) do
    case Ecto.UUID.cast(partner_id) do
      {:ok, partner_id} ->
        send_json(conn, 200, %{data: Enum.map(Inbox.list(partner_id), &render/1)})

      :error ->
        send_json(conn, 404, %{error: "unknown partner"})
    end
  end

  defp handle(conn, _partner_id),
    do: conn |> put_resp_header("allow", "GET, POST") |> send_resp(405, "")

  defp receive_delivery(conn, endpoint) do
    {:ok, body, conn} = read_body(conn, length: @max_body)

    verified? =
      Webhooks.verify_delivery(endpoint.secret, conn.req_headers, body, System.os_time(:second)) ==
        :ok

    webhook_id = conn |> get_req_header("webhook-id") |> List.first()
    status = status(verified?, conn, endpoint.partner_id, webhook_id)
    payload = decode(body)

    :ok =
      Inbox.record(endpoint.partner_id, %{
        webhook_id: webhook_id,
        event_type: (is_map(payload) && payload["type"]) || nil,
        verified: verified?,
        answered_with: status,
        received_at: DateTime.utc_now(),
        payload: payload
      })

    send_resp(conn, status, "")
  end

  # A verified delivery answers 204, unless the query chose a failure, for
  # its first `times` arrivals or for every one.
  defp status(false, _conn, _partner_id, _webhook_id), do: 401

  defp status(true, conn, partner_id, webhook_id) do
    query = fetch_query_params(conn).query_params
    arrival = Inbox.arrive(partner_id, webhook_id)

    with {fail, ""} when fail in 400..599 <- Integer.parse(Map.get(query, "fail", "")),
         true <- failing?(Map.get(query, "times"), arrival) do
      fail
    else
      _accepted -> 204
    end
  end

  defp failing?(nil, _arrival), do: true

  defp failing?(times, arrival) do
    case Integer.parse(times) do
      {times, ""} -> arrival <= times
      _invalid -> true
    end
  end

  defp decode(body) do
    case Jason.decode(body) do
      {:ok, payload} -> payload
      {:error, _reason} -> body
    end
  end

  defp render(delivery) do
    %{
      webhookId: delivery.webhook_id,
      eventType: delivery.event_type,
      verified: delivery.verified,
      answeredWith: delivery.answered_with,
      receivedAt: delivery.received_at,
      payload: delivery.payload
    }
  end

  defp send_json(conn, status, document) do
    conn
    |> put_resp_content_type("application/json")
    |> send_resp(status, Jason.encode!(document))
  end
end
