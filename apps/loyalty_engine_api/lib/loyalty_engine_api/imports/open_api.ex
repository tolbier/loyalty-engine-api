defmodule LoyaltyEngineApi.Imports.OpenApi do
  @moduledoc "OpenAPI schemas of the imports' documents and of their files (D40, D68)."

  defmodule Import do
    @moduledoc "OpenAPI schema of an `imports` resource."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %Schema{
        OpenApiSchema.resource("imports",
          attributes:
            OpenApiSchema.object(%{
              status: %Schema{type: :string, enum: ["processing", "completed"]},
              totalRows: %Schema{
                type: :integer,
                minimum: 1,
                description: "The file's customers and operations"
              },
              insertedAt: %Schema{type: :string, format: :"date-time"}
            })
        )
        | title: "Import",
          description: "A file of a partner's customers and operations on them"
      },
      struct?: false
    )
  end

  defmodule ImportDocument do
    @moduledoc "OpenAPI schema of a document with one import."

    require OpenApiSpex

    alias LoyaltyEngineApi.Imports.OpenApi.Import
    alias LoyaltyEngineApi.JsonApi.OpenApiSchema

    OpenApiSpex.schema(
      %{OpenApiSchema.object(%{data: Import}) | title: "ImportDocument"},
      struct?: false
    )
  end

  defmodule ImportFile do
    @moduledoc "OpenAPI schema of an imported file, in JSON Lines."

    require OpenApiSpex

    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %Schema{
        title: "ImportFile",
        type: :string,
        description: "One JSON object per line, the customers before the operations",
        example: """
        {"record":"customer","customerReference":"C-123","name":"Ada Lovelace","email":"ada@example.com"}
        {"record":"operation","customerReference":"C-123","operationId":"op-001","type":"earn","currency":"DEMO","amount":500,"externalReference":"order-42"}
        """
      },
      struct?: false
    )
  end
end
