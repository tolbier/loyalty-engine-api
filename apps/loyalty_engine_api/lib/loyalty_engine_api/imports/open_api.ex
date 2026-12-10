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
              pendingRows: %Schema{type: :integer, minimum: 0},
              appliedRows: %Schema{type: :integer, minimum: 0},
              failedRows: %Schema{type: :integer, minimum: 0},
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

  defmodule ImportCollection do
    @moduledoc "OpenAPI schema of a document with a page of imports."

    require OpenApiSpex

    alias LoyaltyEngineApi.Imports.OpenApi.Import
    alias LoyaltyEngineApi.JsonApi.OpenApiSchema

    OpenApiSpex.schema(
      %{OpenApiSchema.collection(Import) | title: "ImportCollection"},
      struct?: false
    )
  end

  defmodule ImportRow do
    @moduledoc "OpenAPI schema of an `importRows` resource."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    text = %Schema{type: :string}
    optional_text = %Schema{type: :string, nullable: true}

    customer = OpenApiSchema.object(%{name: optional_text, email: optional_text})

    operation =
      OpenApiSchema.object(%{
        operationId: text,
        type: %Schema{type: :string, enum: ["earn", "redeem"]},
        currency: text,
        amount: %Schema{type: :integer},
        externalReference: optional_text
      })

    attributes =
      OpenApiSchema.object(%{
        line: %Schema{type: :integer, minimum: 1, description: "Its line of the file"},
        record: %Schema{type: :string, enum: ["customer", "operation"]},
        customerReference: text,
        data: %Schema{
          oneOf: [customer, operation],
          description: "The rest of its fields, as its record has them"
        },
        status: %Schema{type: :string, enum: ["pending", "applied", "failed"]},
        reason: %Schema{
          optional_text
          | description: "The code of why it failed, such as `unknown_customer`"
        },
        transactionId: %Schema{
          type: :string,
          format: :uuid,
          nullable: true,
          description: "The transaction of an applied operation"
        }
      })

    resource = OpenApiSchema.resource("importRows", attributes: attributes)
    id = %Schema{type: :string, description: "The import's id and the line, joined by a colon"}

    OpenApiSpex.schema(
      %Schema{resource | properties: Map.put(resource.properties, :id, id), title: "ImportRow"},
      struct?: false
    )
  end

  defmodule ImportRowCollection do
    @moduledoc "OpenAPI schema of a document with a page of an import's rows."

    require OpenApiSpex

    alias LoyaltyEngineApi.Imports.OpenApi.ImportRow
    alias LoyaltyEngineApi.JsonApi.OpenApiSchema

    OpenApiSpex.schema(
      %{OpenApiSchema.collection(ImportRow) | title: "ImportRowCollection"},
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
