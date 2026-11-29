defmodule LoyaltyEngineApi.JsonApi.ContentType do
  @moduledoc """
  Plug that rejects a request with a body without `Content-Type:
  application/vnd.api+json`, with no media type parameters, with `415` (D17).
  The endpoint runs it before `Plug.Parsers`, so a body of another media type is
  never decoded. A request has a body when it has a `content-type`,
  `content-length` other than `0`, or `transfer-encoding` header.
  """

  @behaviour Plug

  alias LoyaltyEngineApi.JsonApi.Error
  alias LoyaltyEngineApi.JsonApi.Response

  @impl true
  @spec init(term()) :: term()
  def init(opts), do: opts

  @impl true
  @spec call(Plug.Conn.t(), term()) :: Plug.Conn.t()
  def call(conn, _opts) do
    if not body?(conn) or
         Plug.Conn.get_req_header(conn, "content-type") == [Response.media_type()] do
      conn
    else
      conn
      |> Response.send_errors(415, [Error.new(415)])
      |> Plug.Conn.halt()
    end
  end

  defp body?(conn) do
    Enum.any?(conn.req_headers, fn
      {"content-type", _value} -> true
      {"transfer-encoding", _value} -> true
      {"content-length", length} -> length != "0"
      _header -> false
    end)
  end
end
