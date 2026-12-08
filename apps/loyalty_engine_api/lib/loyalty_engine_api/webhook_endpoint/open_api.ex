defmodule LoyaltyEngineApi.WebhookEndpoint.OpenApi do
  @moduledoc "OpenAPI schemas of the webhook endpoint documents and of its request (D62)."

  defmodule Attributes do
    @moduledoc "The attributes of a `webhookEndpoints` resource."

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    @doc "The attributes schema, merged with `extra` properties."
    @spec schema(%{atom() => Schema.t()}) :: Schema.t()
    def schema(extra \\ %{}) do
      timestamp = %Schema{type: :string, format: :"date-time"}

      OpenApiSchema.object(
        Map.merge(
          %{
            url: %Schema{type: :string, format: :uri, description: "An https URL"},
            enabled: %Schema{type: :boolean, description: "Whether movements notify it"},
            demoReceiver: %Schema{
              type: :boolean,
              description: "Whether it is the demo receiver, every partner's default"
            },
            insertedAt: timestamp,
            updatedAt: timestamp
          },
          extra
        )
      )
    end
  end

  defmodule Endpoint do
    @moduledoc "OpenAPI schema of a `webhookEndpoints` resource, without its secret."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.WebhookEndpoint.OpenApi

    OpenApiSpex.schema(
      %{
        OpenApiSchema.resource("webhookEndpoints", attributes: OpenApi.Attributes.schema())
        | title: "WebhookEndpoint"
      },
      struct?: false
    )
  end

  defmodule EndpointWithSecret do
    @moduledoc "OpenAPI schema of a `webhookEndpoints` resource with its secret."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.WebhookEndpoint.OpenApi
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.resource("webhookEndpoints",
          attributes:
            OpenApi.Attributes.schema(%{
              secret: %Schema{
                type: :string,
                description: "The `whsec_…` secret that signs the events, shown only once"
              }
            })
        )
        | title: "WebhookEndpointWithSecret"
      },
      struct?: false
    )
  end

  defmodule EndpointDocument do
    @moduledoc "OpenAPI schema of a document with the webhook endpoint."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.WebhookEndpoint.OpenApi

    OpenApiSpex.schema(
      %{OpenApiSchema.object(%{data: OpenApi.Endpoint}) | title: "WebhookEndpointDocument"},
      struct?: false
    )
  end

  defmodule SecretDocument do
    @moduledoc "OpenAPI schema of a document with the webhook endpoint and its secret."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.WebhookEndpoint.OpenApi

    OpenApiSpex.schema(
      %{
        OpenApiSchema.object(%{data: OpenApi.EndpointWithSecret})
        | title: "WebhookEndpointSecretDocument"
      },
      struct?: false
    )
  end

  defmodule EndpointRequest do
    @moduledoc "OpenAPI schema of the request that sets the webhook endpoint."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.request(
          "webhookEndpoints",
          OpenApiSchema.object(
            %{
              url: %Schema{
                type: :string,
                maxLength: 2048,
                example: "https://shop.example.com/webhooks"
              },
              enabled: %Schema{type: :boolean, default: true},
              demoReceiver: %Schema{
                type: :boolean,
                description: "true points the endpoint at the demo receiver, without a url"
              }
            },
            [:url, :enabled, :demoReceiver]
          )
        )
        | title: "WebhookEndpointRequest"
      },
      struct?: false
    )
  end
end
