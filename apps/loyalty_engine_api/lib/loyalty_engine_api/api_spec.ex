defmodule LoyaltyEngineApi.ApiSpec do
  @moduledoc """
  The OpenAPI document of the API (D40), built from the router and the
  operations each controller declares. It is served at `/api/openapi`, shown
  by the Scalar page at `/api/docs`, and exported to `openapi.json`.
  """

  @behaviour OpenApiSpex.OpenApi

  alias OpenApiSpex.Info
  alias OpenApiSpex.OpenApi
  alias OpenApiSpex.Paths

  @version Mix.Project.config()[:version]

  @impl true
  @spec spec() :: OpenApi.t()
  def spec do
    %OpenApi{
      info: %Info{
        title: "Loyalty Engine API",
        version: @version,
        description: """
        Members, wallets, and a double-entry points ledger, as a JSON:API
        (`application/vnd.api+json`). Actions that move points require an
        `Idempotency-Key` header, and a retry with the same key and request
        returns the same transaction.
        """
      },
      paths: documented_paths()
    }
    |> OpenApiSpex.resolve_schema_modules()
  end

  @doc """
  Whether the document describes a route of the router: the versioned
  resources and the unversioned health check. The routes without a version,
  kept until step 7.4, are not documented.
  """
  @spec documented_route?(%{path: String.t()}) :: boolean()
  def documented_route?(%{path: path}),
    do: path == "/api/health" or String.starts_with?(path, "/api/v1/")

  defp documented_paths do
    LoyaltyEngineApi.Router.__routes__()
    |> Enum.filter(&documented_route?/1)
    |> Paths.from_routes()
  end
end
