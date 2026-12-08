defmodule LoyaltyEngineApi.ApiDocs.Controller do
  @moduledoc """
  Serves the API reference: a Scalar page that renders the partner's OpenAPI
  document of `/api/openapi` (D40, D63), or, in development only, the
  internal one of `/dev/api/openapi`. Scalar loads from a CDN, pinned to its major version.
  The page mounts it on `#scalar`: the Scalar script also mounts itself,
  without configuration, on any element with the id `api-reference`, which
  would show a second, empty reference.
  """

  use LoyaltyEngineApi, :controller

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, _params), do: html(conn, page("Loyalty Engine Partner API", "/api/openapi"))

  @spec internal(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def internal(conn, _params),
    do: html(conn, page("Loyalty Engine API, internal", "/dev/api/openapi"))

  defp page(title, url) do
    """
    <!doctype html>
    <html lang="en">
      <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <title>#{title}</title>
      </head>
      <body>
        <div id="scalar"></div>
        <script src="https://cdn.jsdelivr.net/npm/@scalar/api-reference@1"></script>
        <script>Scalar.createApiReference("#scalar", {url: "#{url}"})</script>
      </body>
    </html>
    """
  end
end
