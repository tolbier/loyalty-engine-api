defmodule LoyaltyEngineApi.Health.OpenApi do
  @moduledoc """
  OpenAPI schema of the readiness document (D40).
  """

  defmodule Readiness do
    @moduledoc "OpenAPI schema of the document of a ready service."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %Schema{
        OpenApiSchema.object(%{
          meta: OpenApiSchema.object(%{status: %Schema{type: :string, enum: ["ok"]}})
        })
        | title: "Readiness"
      },
      struct?: false
    )
  end
end
