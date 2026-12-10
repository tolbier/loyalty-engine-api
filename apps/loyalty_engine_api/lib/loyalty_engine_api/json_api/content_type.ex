defmodule LoyaltyEngineApi.JsonApi.ContentType do
  @moduledoc """
  Plug that rejects a request with a body without `Content-Type:
  application/vnd.api+json`, with no media type parameters, with `415` (D17).
  The endpoint runs it before `Plug.Parsers`, so a body of another media type is
  never decoded. A request has a body when it has a `content-type`,
  `content-length` other than `0`, or `transfer-encoding` header.

  The `:exceptions` option maps the method and path of a route that takes
  another media type to that type, such as the file of an import (D68).
  """

  @behaviour Plug

  alias LoyaltyEngineApi.JsonApi.Error
  alias LoyaltyEngineApi.JsonApi.Response

  @typedoc "The media type of each route that takes another, by method and path."
  @type exceptions :: %{optional({String.t(), String.t()}) => String.t()}

  @impl true
  @spec init(keyword()) :: exceptions()
  def init(opts), do: Keyword.get(opts, :exceptions, %{})

  @impl true
  @spec call(Plug.Conn.t(), exceptions()) :: Plug.Conn.t()
  def call(conn, exceptions) do
    media_type =
      Map.get(exceptions, {conn.method, conn.request_path}, Response.media_type())

    if not body?(conn) or Plug.Conn.get_req_header(conn, "content-type") == [media_type] do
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
