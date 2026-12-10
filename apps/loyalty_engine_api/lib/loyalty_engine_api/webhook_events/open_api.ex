defmodule LoyaltyEngineApi.WebhookEvents.OpenApi do
  @moduledoc "OpenAPI schemas of the webhook event documents (D62)."

  defmodule Attributes do
    @moduledoc "The attributes of a `webhookEvents` resource."

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    @doc "The resource schema, with its attributes merged with `extra` properties."
    @spec resource(%{atom() => Schema.t()}) :: Schema.t()
    def resource(extra \\ %{}) do
      timestamp = %Schema{type: :string, format: :"date-time"}

      attributes =
        OpenApiSchema.object(
          Map.merge(
            %{
              eventType: %Schema{
                type: :string,
                enum: [
                  "transaction.earned",
                  "transaction.redeemed",
                  "transaction.reversed",
                  "import.completed"
                ]
              },
              status: %Schema{type: :string, enum: ["pending", "delivered", "failed"]},
              transactionId: %Schema{
                type: :string,
                format: :uuid,
                nullable: true,
                description: "The movement notified; null for `import.completed`"
              },
              importId: %Schema{
                type: :string,
                format: :uuid,
                nullable: true,
                description: "The import notified; null unless `import.completed`"
              },
              insertedAt: timestamp,
              updatedAt: timestamp
            },
            extra
          )
        )

      resource = OpenApiSchema.resource("webhookEvents", attributes: attributes)

      id = %Schema{
        type: :string,
        pattern: "^evt_",
        description: "The `webhook-id` it is sent with"
      }

      %Schema{resource | properties: Map.put(resource.properties, :id, id)}
    end

    @doc "An attempt: its number, URL, answer or error, and duration."
    @spec attempt() :: Schema.t()
    def attempt do
      OpenApiSchema.object(%{
        number: %Schema{type: :integer, minimum: 1},
        url: %Schema{type: :string},
        statusCode: %Schema{
          type: :integer,
          nullable: true,
          description: "The answer's status; null when none arrived"
        },
        error: %Schema{
          type: :string,
          nullable: true,
          description: "Why no answer arrived, such as a timeout"
        },
        durationMs: %Schema{type: :integer, minimum: 0},
        attemptedAt: %Schema{type: :string, format: :"date-time"}
      })
    end
  end

  defmodule Event do
    @moduledoc "OpenAPI schema of a `webhookEvents` resource."

    require OpenApiSpex

    alias LoyaltyEngineApi.WebhookEvents.OpenApi

    OpenApiSpex.schema(%{OpenApi.Attributes.resource() | title: "WebhookEvent"}, struct?: false)
  end

  defmodule DetailedEvent do
    @moduledoc "OpenAPI schema of a `webhookEvents` resource with its payload and attempts."

    require OpenApiSpex

    alias LoyaltyEngineApi.WebhookEvents.OpenApi
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApi.Attributes.resource(%{
          payload: %Schema{
            type: :object,
            additionalProperties: true,
            description: "The body every attempt posts: id, type, timestamp, and data"
          },
          attempts: %Schema{type: :array, items: OpenApi.Attributes.attempt()}
        })
        | title: "DetailedWebhookEvent"
      },
      struct?: false
    )
  end

  defmodule EventDocument do
    @moduledoc "OpenAPI schema of a document with one webhook event."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.WebhookEvents.OpenApi

    OpenApiSpex.schema(
      %{OpenApiSchema.object(%{data: OpenApi.Event}) | title: "WebhookEventDocument"},
      struct?: false
    )
  end

  defmodule DetailedEventDocument do
    @moduledoc "OpenAPI schema of a document with one webhook event and its attempts."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.WebhookEvents.OpenApi

    OpenApiSpex.schema(
      %{
        OpenApiSchema.object(%{data: OpenApi.DetailedEvent})
        | title: "DetailedWebhookEventDocument"
      },
      struct?: false
    )
  end

  defmodule EventCollection do
    @moduledoc "OpenAPI schema of a document with a page of webhook events."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.WebhookEvents.OpenApi

    OpenApiSpex.schema(
      %{OpenApiSchema.collection(OpenApi.Event) | title: "WebhookEventCollection"},
      struct?: false
    )
  end
end
