defmodule LoyaltyEngineApi.ApiKeys.OpenApi do
  @moduledoc """
  OpenAPI schemas of the API key documents and of the requests that create a
  key and limit it to address ranges (D40, D47).
  """

  defmodule Attributes do
    @moduledoc "The attributes and relationships of an `apiKeys` resource."

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    @doc "The address ranges a key is accepted from, an empty list for any address."
    @spec allowed_ips() :: Schema.t()
    def allowed_ips do
      %Schema{
        type: :array,
        maxItems: LoyaltyEngine.Identity.max_allowed_ips(),
        items: %Schema{type: :string, example: "203.0.113.0/24"},
        description:
          "IPv4 or IPv6 ranges in CIDR notation, or single addresses, the key is " <>
            "accepted from; empty for any address. Answered in canonical form."
      }
    end

    @doc "The attributes schema, merged with `extra` properties."
    @spec schema(%{atom() => Schema.t()}) :: Schema.t()
    def schema(extra \\ %{}) do
      timestamp = %Schema{type: :string, format: :"date-time"}

      OpenApiSchema.object(
        Map.merge(
          %{
            name: %Schema{type: :string, maxLength: 100},
            prefix: %Schema{
              type: :string,
              description: "The start of the key, `le_live_<id>`, to recognize it"
            },
            allowedIps: allowed_ips(),
            insertedAt: timestamp,
            lastUsedAt: %Schema{timestamp | nullable: true},
            revokedAt: %Schema{timestamp | nullable: true}
          },
          extra
        )
      )
    end

    @doc "The users who created and revoked a key (D52), empty for keys before step 7.17."
    @spec relationships() :: %{atom() => Schema.t()}
    def relationships do
      %{
        createdBy: OpenApiSchema.to_one("users", true),
        revokedBy: OpenApiSchema.to_one("users", true)
      }
    end
  end

  defmodule ApiKey do
    @moduledoc "OpenAPI schema of an `apiKeys` resource, without its secret."

    require OpenApiSpex

    alias LoyaltyEngineApi.ApiKeys.OpenApi
    alias LoyaltyEngineApi.JsonApi.OpenApiSchema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.resource("apiKeys",
          attributes: OpenApi.Attributes.schema(),
          relationships: OpenApi.Attributes.relationships()
        )
        | title: "ApiKey"
      },
      struct?: false
    )
  end

  defmodule CreatedApiKey do
    @moduledoc "OpenAPI schema of a new `apiKeys` resource, with its secret."

    require OpenApiSpex

    alias LoyaltyEngineApi.ApiKeys.OpenApi
    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.resource("apiKeys",
          attributes:
            OpenApi.Attributes.schema(%{
              key: %Schema{type: :string, description: "The secret, shown only once"}
            }),
          relationships: OpenApi.Attributes.relationships()
        )
        | title: "CreatedApiKey"
      },
      struct?: false
    )
  end

  defmodule ApiKeyDocument do
    @moduledoc "OpenAPI schema of a document with one API key."

    require OpenApiSpex

    alias LoyaltyEngineApi.ApiKeys.OpenApi
    alias LoyaltyEngineApi.JsonApi.OpenApiSchema

    OpenApiSpex.schema(
      %{OpenApiSchema.object(%{data: OpenApi.ApiKey}) | title: "ApiKeyDocument"},
      struct?: false
    )
  end

  defmodule CreatedApiKeyDocument do
    @moduledoc "OpenAPI schema of a document with a new API key and its secret."

    require OpenApiSpex

    alias LoyaltyEngineApi.ApiKeys.OpenApi
    alias LoyaltyEngineApi.JsonApi.OpenApiSchema

    OpenApiSpex.schema(
      %{OpenApiSchema.object(%{data: OpenApi.CreatedApiKey}) | title: "CreatedApiKeyDocument"},
      struct?: false
    )
  end

  defmodule ApiKeyCollection do
    @moduledoc "OpenAPI schema of a document with the API keys of the partner."

    require OpenApiSpex

    alias LoyaltyEngineApi.ApiKeys.OpenApi
    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.object(%{data: %Schema{type: :array, items: OpenApi.ApiKey}})
        | title: "ApiKeyCollection"
      },
      struct?: false
    )
  end

  defmodule ApiKeyCreation do
    @moduledoc "OpenAPI schema of the request that creates an API key."

    require OpenApiSpex

    alias LoyaltyEngineApi.ApiKeys.OpenApi
    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.request(
          "apiKeys",
          OpenApiSchema.object(
            %{
              name: %Schema{type: :string, maxLength: 100, example: "Shop"},
              allowedIps: OpenApi.Attributes.allowed_ips()
            },
            [:allowedIps]
          )
        )
        | title: "ApiKeyCreation"
      },
      struct?: false
    )
  end

  defmodule ApiKeyUpdate do
    @moduledoc "OpenAPI schema of the request that replaces an API key's address ranges."

    require OpenApiSpex

    alias LoyaltyEngineApi.ApiKeys.OpenApi
    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.object(%{
          data:
            OpenApiSchema.object(%{
              type: %Schema{type: :string, enum: ["apiKeys"]},
              id: %Schema{
                type: :string,
                format: :uuid,
                description: "The key's id, as in the path"
              },
              attributes: OpenApiSchema.object(%{allowedIps: OpenApi.Attributes.allowed_ips()})
            })
        })
        | title: "ApiKeyUpdate"
      },
      struct?: false
    )
  end
end
