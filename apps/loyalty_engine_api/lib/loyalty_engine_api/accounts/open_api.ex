defmodule LoyaltyEngineApi.Accounts.OpenApi do
  @moduledoc """
  OpenAPI schema of the `accounts` resources, included in other
  documents (D40).
  """

  defmodule Account do
    @moduledoc "OpenAPI schema of an `accounts` resource, included in other documents (D24)."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %Schema{
        OpenApiSchema.resource("accounts",
          attributes:
            OpenApiSchema.object(%{
              currency: %Schema{type: :string, description: "Currency of the program"},
              balance: %Schema{type: :integer, minimum: 0}
            }),
          relationships: %{wallet: OpenApiSchema.to_one("wallets")}
        )
        | title: "Account",
          description: "The balance of a wallet in one program"
      },
      struct?: false
    )
  end
end
