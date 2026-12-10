defmodule LoyaltyEngineApi.Sessions.Throttle do
  @moduledoc """
  Limits the requests for links, to sign in (D42) or to verify an email (D67): 20 per hour from a client
  address, and 5 per hour for an email, without regard to case. They protect
  the inboxes of users and the reputation of the sending domain.

  The client address is the request's peer, or, behind a proxy, the header the
  `:client_ip_header` setting names, such as `fly-client-ip` on Fly.io, whose
  proxy sets it.
  """

  alias LoyaltyEngineApi.JsonApi.Error
  alias LoyaltyEngineApi.JsonApi.Response
  alias LoyaltyEngineApi.RateLimit

  @window :timer.hours(1)
  @per_address 20
  @per_email 5

  @doc "Counts a request, or returns how many seconds to wait when over a limit."
  @spec check(Plug.Conn.t(), term()) :: :ok | {:error, {:too_many_requests, pos_integer()}}
  def check(conn, email) do
    with :ok <- hit("address:" <> client_address(conn), @per_address) do
      if is_binary(email),
        do: hit("email:" <> (email |> String.trim() |> String.downcase()), @per_email),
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
    case RateLimit.hit(key, @window, limit) do
      {:allow, _count} -> :ok
      {:deny, retry_ms} -> {:error, {:too_many_requests, div(retry_ms, 1000) + 1}}
    end
  end

  defp client_address(conn) do
    header = Application.get_env(:loyalty_engine_api, :client_ip_header)

    case header && Plug.Conn.get_req_header(conn, header) do
      [address | _rest] -> address
      _none -> conn.remote_ip |> :inet.ntoa() |> to_string()
    end
  end
end
