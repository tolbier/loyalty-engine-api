defmodule LoyaltyEngineApi.Wallets.OpenApi do
  @moduledoc """
  OpenAPI schemas of the wallets documents (D40).
  """

  defmodule Wallet do
    @moduledoc "OpenAPI schema of a `wallets` resource."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %Schema{
        OpenApiSchema.resource("wallets",
          relationships: %{
            member: OpenApiSchema.to_one("members"),
            accounts: OpenApiSchema.to_many("accounts")
          },
          self_link?: true
        )
        | title: "Wallet",
          description: "A member's wallet, with one account per program it holds points of"
      },
      struct?: false
    )
  end

  defmodule WalletDocument do
    @moduledoc "OpenAPI schema of a document with one wallet and its accounts."

    require OpenApiSpex

    alias LoyaltyEngineApi.Accounts.OpenApi.Account
    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Wallets.OpenApi.Wallet

    OpenApiSpex.schema(%{OpenApiSchema.document(Wallet, Account) | title: "WalletDocument"},
      struct?: false
    )
  end

  defmodule WalletCollection do
    @moduledoc "OpenAPI schema of a document with a page of wallets and their accounts."

    require OpenApiSpex

    alias LoyaltyEngineApi.Accounts.OpenApi.Account
    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Wallets.OpenApi.Wallet

    OpenApiSpex.schema(%{OpenApiSchema.collection(Wallet, Account) | title: "WalletCollection"},
      struct?: false
    )
  end
end
