defmodule LoyaltyEngineApi.Sessions.Throttle do
  @moduledoc """
  Limits the requests for links, to sign in (D42) or to verify an email (D67),
  from a client address and for an email, without regard to case, in a
  window: by default 20 and 5 an hour, as configured (D70). They protect
  the inboxes of users and the reputation of the sending domain.

  The client address is the one `LoyaltyEngineApi.ClientAddress` gives.
  """

  alias LoyaltyEngineApi.ClientAddress
  alias LoyaltyEngineApi.JsonApi.Error
  alias LoyaltyEngineApi.JsonApi.Response
  alias LoyaltyEngineApi.RateLimit

  @doc "Counts a request, or returns how many seconds to wait when over a limit."
  @spec check(Plug.Conn.t(), term()) :: :ok | {:error, {:too_many_requests, pos_integer()}}
  def check(conn, email) do
    with :ok <- hit("address:" <> ClientAddress.text(conn), setting(:per_address)) do
      if is_binary(email),
        do: hit("email:" <> (email |> String.trim() |> String.downcase()), setting(:per_email)),
        else: :ok
    end
  end

  @doc """
  Answers `429` to a request over a limit, with the seconds to wait in
  `Retry-After` and the detail of the error.
  """
  @spec send_too_many_requests(Plug.Conn.t(), pos_integer(), String.t()) :: Plug.Conn.t()
  def send_too_many_requests(conn, retry_after_s, detail) do
    conn
    |> Plug.Conn.put_resp_header("retry-after", Integer.to_string(retry_after_s))
    |> Response.send_errors(429, [Error.new(429, detail: detail)])
  end

  defp hit(key, limit) do
    case RateLimit.hit(key, setting(:window_ms), limit) do
      {:allow, _count} -> :ok
      {:deny, retry_ms} -> {:error, {:too_many_requests, div(retry_ms, 1000) + 1}}
    end
  end

  defp setting(key),
    do: :loyalty_engine_api |> Application.fetch_env!(__MODULE__) |> Keyword.fetch!(key)
end
