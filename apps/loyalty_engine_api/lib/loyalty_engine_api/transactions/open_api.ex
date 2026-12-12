defmodule LoyaltyEngineApi.Transactions.OpenApi do
  @moduledoc """
  OpenAPI schemas of the transactions documents and of the ledger action
  requests (D40).
  """

  defmodule Transaction do
    @moduledoc "OpenAPI schema of a `transactions` resource."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %Schema{
        OpenApiSchema.resource("transactions",
          attributes:
            OpenApiSchema.object(%{
              kind: %Schema{type: :string, enum: ["earn", "redeem", "reversal"]},
              reason: %Schema{
                type: :string,
                nullable: true,
                description: "Reversal reason code"
              },
              externalReference: %Schema{type: :string, nullable: true},
              insertedAt: %Schema{type: :string, format: :"date-time"},
              entries: %Schema{
                type: :array,
                description: "Double-entry postings; their amounts add up to zero",
                items:
                  OpenApiSchema.object(%{
                    account: %Schema{type: :string, description: "Public id of the account"},
                    currency: %Schema{type: :string},
                    amount: %Schema{type: :integer, description: "Signed amount"}
                  })
              }
            }),
          relationships: %{
            accounts: OpenApiSchema.to_many("accounts"),
            reverses: OpenApiSchema.to_one("transactions", true),
            actor: %{
              OpenApiSchema.to_one(["users", "apiKeys"], true)
              | description: "The user or API key that recorded it (D52); empty before step 7.17"
            }
          },
          self_link?: true
        )
        | title: "Transaction",
          description: "A ledger transaction: an earn, a redemption, or a reversal"
      },
      struct?: false
    )
  end

  defmodule TransactionDocument do
    @moduledoc "OpenAPI schema of a document with one transaction and its member accounts."

    require OpenApiSpex

    alias LoyaltyEngineApi.Accounts.OpenApi.Account
    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Transactions.OpenApi.Transaction

    OpenApiSpex.schema(
      %{OpenApiSchema.document(Transaction, Account) | title: "TransactionDocument"},
      struct?: false
    )
  end

  defmodule TransactionCollection do
    @moduledoc "OpenAPI schema of a document with a page of transactions and their member accounts."

    require OpenApiSpex

    alias LoyaltyEngineApi.Accounts.OpenApi.Account
    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Transactions.OpenApi.Transaction

    OpenApiSpex.schema(
      %{OpenApiSchema.collection(Transaction, Account) | title: "TransactionCollection"},
      struct?: false
    )
  end

  defmodule PartnerTransactionIncluded do
    @moduledoc "OpenAPI schema of a resource included in a page of the partner's transactions."

    require OpenApiSpex

    alias LoyaltyEngineApi.Accounts.OpenApi.Account
    alias LoyaltyEngineApi.Members.OpenApi.Member
    alias LoyaltyEngineApi.Wallets.OpenApi.Wallet
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %Schema{title: "PartnerTransactionIncluded", oneOf: [Account, Wallet, Member]},
      struct?: false
    )
  end

  defmodule PartnerTransactionCollection do
    @moduledoc """
    OpenAPI schema of a document with a page of the partner's transactions,
    their member accounts, those accounts' wallets, and their members.
    """

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias LoyaltyEngineApi.Transactions.OpenApi.PartnerTransactionIncluded
    alias LoyaltyEngineApi.Transactions.OpenApi.Transaction

    OpenApiSpex.schema(
      %{
        OpenApiSchema.collection(Transaction, PartnerTransactionIncluded)
        | title: "PartnerTransactionCollection"
      },
      struct?: false
    )
  end

  defmodule Movement do
    @moduledoc "OpenAPI schema of the request document of an earn or a redemption."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %Schema{
        OpenApiSchema.request("transactions", %Schema{
          type: :object,
          required: [:currency, :amount],
          properties: %{
            currency: %Schema{
              type: :string,
              description: "Currency of the program",
              example: "DEMO"
            },
            amount: %Schema{
              type: :integer,
              minimum: 1,
              maximum: LoyaltyEngine.Ledger.max_amount(),
              example: 100
            },
            externalReference: %Schema{type: :string, maxLength: 255}
          }
        })
        | title: "Movement"
      },
      struct?: false
    )
  end

  defmodule Reversal do
    @moduledoc "OpenAPI schema of the request document that reverses a transaction."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(
      %Schema{
        OpenApiSchema.request("transactions", %Schema{
          type: :object,
          required: [:reason],
          properties: %{
            reason: %Schema{type: :string, description: "Reversal reason code"},
            externalReference: %Schema{type: :string, maxLength: 255}
          }
        })
        | title: "Reversal"
      },
      struct?: false
    )
  end
end
