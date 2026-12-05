defmodule LoyaltyEngineApi.Activity.OpenApi do
  @moduledoc "OpenAPI schemas of the partner's activity document (D50)."

  defmodule Activity do
    @moduledoc "OpenAPI schema of an `activities` resource."

    require OpenApiSpex

    alias LoyaltyEngineApi.JsonApi.OpenApiSchema
    alias OpenApiSpex.Schema

    points = %Schema{type: :integer, minimum: 0}

    program =
      OpenApiSchema.object(%{
        name: %Schema{type: :string},
        currency: %Schema{type: :string},
        earned: points,
        redeemed: points,
        outstanding: points
      })

    OpenApiSpex.schema(
      %Schema{
        OpenApiSchema.resource("activities",
          attributes:
            OpenApiSchema.object(%{
              memberCount: points,
              programs: %Schema{type: :array, items: program}
            }),
          relationships: %{latestTransactions: OpenApiSchema.to_many("transactions")},
          self_link?: true
        )
        | title: "Activity",
          description:
            "A partner's members, net points per program, and latest transactions; " <>
              "earned and redeemed are net of reversals"
      },
      struct?: false
    )
  end

  defmodule Included do
    @moduledoc "OpenAPI schema of a resource included in the activity document."

    require OpenApiSpex

    alias LoyaltyEngineApi.Accounts.OpenApi.Account
    alias LoyaltyEngineApi.Transactions.OpenApi.Transaction
    alias LoyaltyEngineApi.Wallets.OpenApi.Wallet
    alias OpenApiSpex.Schema

    OpenApiSpex.schema(%Schema{title: "ActivityIncluded", oneOf: [Transaction, Account, Wallet]},
      struct?: false
    )
  end

  defmodule ActivityDocument do
    @moduledoc "OpenAPI schema of the document with a partner's activity."

    require OpenApiSpex

    alias LoyaltyEngineApi.Activity.OpenApi.Activity
    alias LoyaltyEngineApi.Activity.OpenApi.Included
    alias LoyaltyEngineApi.JsonApi.OpenApiSchema

    OpenApiSpex.schema(%{OpenApiSchema.document(Activity, Included) | title: "ActivityDocument"},
      struct?: false
    )
  end
end
