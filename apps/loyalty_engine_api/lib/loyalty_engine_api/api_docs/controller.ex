defmodule LoyaltyEngineApi.ApiDocs.Controller do
  @moduledoc """
  Serves the API reference: a Scalar page that renders the OpenAPI document of
  `/api/openapi` (D40). Scalar loads from a CDN, pinned to its major version.
  The document is a source with an explicit slug: without one, Scalar's hash
  routing looks up an empty document slug and the page never loads.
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
      <div id="api-reference"></div>
      <script src="https://cdn.jsdelivr.net/npm/@scalar/api-reference@1"></script>
      <script>
        Scalar.createApiReference("#api-reference", {
          sources: [{url: "/api/openapi", slug: "loyalty-engine-api"}]
        })
      </script>
    </body>
  </html>
  """

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, _params), do: html(conn, @page)
end
