defmodule LoyaltyEngineApi.Settings.OpenApi do
  @moduledoc "OpenAPI schemas of the document with the API's limits in force (D71)."

  defmodule Settings do
    @moduledoc "OpenAPI schema of the `settings` resource."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    positive = fn description -> %Schema{type: :integer, minimum: 1, description: description} end

    OpenApiSpex.schema(
      %Schema{
        OpenApiSchema.object(%{
          type: %Schema{type: :string, enum: ["settings"]},
          id: %Schema{type: :string, enum: ["current"]},
          attributes:
            OpenApiSchema.object(%{
              webhooks:
                OpenApiSchema.object(%{
                  maxAttempts: positive.("Attempts per event, the first one included"),
                  retryDelaysSeconds: %Schema{
                    type: :array,
                    items: %Schema{type: :integer, minimum: 1},
                    description: "Seconds to wait after each failed attempt, in order"
                  },
                  responseTimeoutSeconds: positive.("How long an attempt waits for an answer"),
                  signatureToleranceSeconds:
                    positive.("How far a delivery's timestamp may be from your clock")
                }),
              imports:
                OpenApiSchema.object(%{
                  maxBytes: positive.("The largest file"),
                  maxLines: positive.("The most lines of a file, without the blank ones"),
                  maxLineBytes: positive.("The longest line")
                }),
              pagination:
                OpenApiSchema.object(%{
                  defaultSize: positive.("The page size when none is requested"),
                  maxSize: positive.("The largest page size")
                }),
              movements:
                OpenApiSchema.object(%{maxAmount: positive.("The largest amount of a movement")}),
              apiKeys:
                OpenApiSchema.object(%{
                  maxAllowedIps: positive.("The most address ranges of a key")
                }),
              personalTokens:
                OpenApiSchema.object(%{
                  defaultValiditySeconds:
                    positive.("How long a personal token lasts when it asks for no validity"),
                  maxValidityDays: positive.("The most days a personal token may ask for")
                })
            }),
          links: OpenApiSchema.object(%{self: %Schema{type: :string}})
        })
        | title: "Settings",
          description: "The API's limits in force, the same for every caller"
      },
      struct?: false
    )
  end

  defmodule SettingsDocument do
    @moduledoc "OpenAPI schema of the document with the limits in force."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Settings.OpenApi.Settings

    OpenApiSpex.schema(%{OpenApiSchema.object(%{data: Settings}) | title: "SettingsDocument"},
      struct?: false
    )
  end
end
