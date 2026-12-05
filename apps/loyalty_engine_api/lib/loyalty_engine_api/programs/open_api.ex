defmodule LoyaltyEngineApi.Programs.OpenApi do
  @moduledoc """
  OpenAPI schemas of the programs documents (D40).
  """

  defmodule Program do
    @moduledoc "OpenAPI schema of a `programs` resource."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %Schema{
        OpenApiSchema.resource("programs",
          attributes:
            OpenApiSchema.object(%{
              name: %Schema{type: :string, maxLength: 100},
              currency: %Schema{type: :string, pattern: "^[A-Z0-9]{2,10}$"}
            })
        )
        | title: "Program",
          description: "A partner's loyalty program and the currency of its points"
      },
      struct?: false
    )
  end

  defmodule ProgramCollection do
    @moduledoc "OpenAPI schema of a document with a page of programs."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Programs.OpenApi.Program

    OpenApiSpex.schema(%{OpenApiSchema.collection(Program) | title: "ProgramCollection"},
      struct?: false
    )
  end
end
