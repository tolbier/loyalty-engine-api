defmodule LoyaltyEngineApi.JsonApi.OpenApi do
  @moduledoc """
  OpenAPI schemas that every capability shares, such as the JSON:API
  error document (D40). `JsonApi.OpenApiSchema` builds them.
  """

  defmodule ErrorDocument do
    @moduledoc "A JSON:API error document (D17)."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        title: "ErrorDocument",
        type: :object,
        required: [:errors],
        additionalProperties: false,
        properties: %{
          errors: %Schema{
            type: :array,
            items:
              OpenApiSchema.object(
                %{
                  status: %Schema{type: :string},
                  code: %Schema{type: :string, description: "Stable error code"},
                  title: %Schema{type: :string},
                  detail: %Schema{type: :string},
                  source: %Schema{
                    type: :object,
                    properties: %{pointer: %Schema{type: :string}, header: %Schema{type: :string}},
                    additionalProperties: false
                  }
                },
                [:detail, :source]
              )
          }
        }
      },
      struct?: false
    )
  end
end
