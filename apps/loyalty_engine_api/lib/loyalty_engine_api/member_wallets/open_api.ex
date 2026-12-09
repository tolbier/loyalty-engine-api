defmodule LoyaltyEngineApi.MemberWallets.OpenApi do
  @moduledoc "OpenAPI schemas of a member's own balances and movements (D67)."

  defmodule Account do
    @moduledoc "OpenAPI schema of a member's balance in one program."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.resource("memberAccounts",
          attributes:
            OpenApiSchema.object(%{
              partnerName: %Schema{type: :string},
              programName: %Schema{type: :string},
              currency: %Schema{type: :string},
              balance: %Schema{type: :integer}
            })
        )
        | title: "MemberAccount"
      },
      struct?: false
    )
  end

  defmodule AccountCollection do
    @moduledoc "OpenAPI schema of a document with the member's balances."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.MemberWallets.OpenApi
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.object(%{
          data: %Schema{type: :array, items: OpenApi.Account},
          links: OpenApiSchema.object(%{self: %Schema{type: :string}})
        })
        | title: "MemberAccountCollection"
      },
      struct?: false
    )
  end

  defmodule Movement do
    @moduledoc "OpenAPI schema of one of a member's movements."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %{
        OpenApiSchema.resource("memberMovements",
          attributes:
            OpenApiSchema.object(%{
              kind: %Schema{type: :string, enum: ["earn", "redeem", "reversal"]},
              amount: %Schema{
                type: :integer,
                description: "The points it moved for the member: positive in, negative out"
              },
              partnerName: %Schema{type: :string},
              programName: %Schema{type: :string},
              currency: %Schema{type: :string},
              reason: %Schema{
                type: :string,
                nullable: true,
                description: "Why a reversal was made"
              },
              insertedAt: %Schema{type: :string, format: :"date-time"}
            })
        )
        | title: "MemberMovement"
      },
      struct?: false
    )
  end

  defmodule MovementCollection do
    @moduledoc "OpenAPI schema of a document with a page of the member's movements."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.MemberWallets.OpenApi

    OpenApiSpex.schema(
      %{OpenApiSchema.collection(OpenApi.Movement) | title: "MemberMovementCollection"},
      struct?: false
    )
  end
end
