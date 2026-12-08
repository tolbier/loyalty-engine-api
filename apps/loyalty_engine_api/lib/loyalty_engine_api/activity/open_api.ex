defmodule LoyaltyEngineApi.Activity.OpenApi do
  @moduledoc "OpenAPI schemas of the partner's activity document (D50)."

  defmodule Activity do
    @moduledoc "OpenAPI schema of an `activities` resource."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    points = %Schema{type: :integer, minimum: 0}

    program =
      OpenApiSchema.object(%{
        name: %Schema{type: :string},
        currency: %Schema{type: :string},
        earned: points,
        redeemed: points,
        outstanding: points
      })

    OpenApiSpex.schema(
      %Schema{
        OpenApiSchema.resource("activities",
          attributes:
            OpenApiSchema.object(%{
              memberCount: points,
              programs: %Schema{type: :array, items: program}
            }),
          self_link?: true
        )
        | title: "Activity",
          description:
            "A partner's members and net points per program; " <>
              "earned and redeemed are net of reversals"
      },
      struct?: false
    )
  end

  defmodule ActivityDocument do
    @moduledoc "OpenAPI schema of the document with a partner's activity."

    require OpenApiSpex

    alias LoyaltyEngineApi.Activity.OpenApi.Activity
    alias LoyaltyEngineApi.JsonApi.OpenApiSchema

    OpenApiSpex.schema(%{OpenApiSchema.object(%{data: Activity}) | title: "ActivityDocument"},
      struct?: false
    )
  end
end
