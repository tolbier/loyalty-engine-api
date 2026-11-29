defmodule LoyaltyEngineApi.JsonApi.ContentType do
  @moduledoc """
  Plug that rejects a request body without `Content-Type:
  application/vnd.api+json`, with no media type parameters, with `415` (D17).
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
    if Plug.Conn.get_req_header(conn, "content-type") == [Response.media_type()] do
      conn
    else
      conn
      |> Response.send_errors(415, [Error.new(415)])
      |> Plug.Conn.halt()
    end
  end
end
