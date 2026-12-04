defmodule LoyaltyEngineApi.ApiDocs.Controller do
  @moduledoc """
  Serves the API reference: a Scalar page that renders the OpenAPI document of
  `/api/openapi` (D40). Scalar loads from a CDN, pinned to its major version.
  The page mounts it on `#scalar`: the Scalar script also mounts itself,
  without configuration, on any element with the id `api-reference`, which
  would show a second, empty reference.
  """

  use LoyaltyEngineApi, :controller

  @page """
  <!doctype html>
  <html lang="en">
    <head>
      <meta charset="utf-8">
      <meta name="viewport" content="width=device-width, initial-scale=1">
      <title>Loyalty Engine API</title>
    </head>
    <body>
      <div id="scalar"></div>
      <script src="https://cdn.jsdelivr.net/npm/@scalar/api-reference@1"></script>
      <script>Scalar.createApiReference("#scalar", {url: "/api/openapi"})</script>
    </body>
  </html>
  """

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, _params), do: html(conn, @page)
end
