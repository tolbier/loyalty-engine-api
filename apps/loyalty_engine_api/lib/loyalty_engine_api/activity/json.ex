defmodule LoyaltyEngineApi.Activity.JSON do
  @moduledoc """
  Renders a partner's activity (D50) as one JSON:API `activities` resource,
  whose id is the partner's: the number of members, the net points of each
  program, and the latest transactions, included with the member accounts
  they touch and those accounts' wallets, which lead to their members.
  """

  use LoyaltyEngineApi, :verified_routes

  alias LoyaltyEngineApi.Transactions

  @typedoc "The totals of a program that are rendered."
  @type program_totals :: %{
          program: %{:name => String.t(), :currency => String.t(), optional(atom()) => term()},
          earned: non_neg_integer(),
          redeemed: non_neg_integer(),
          outstanding: non_neg_integer()
        }

  @typedoc "The partner's activity."
  @type activity :: %{
          partner_id: String.t(),
          member_count: non_neg_integer(),
          programs: [program_totals()],
          latest_transactions: [Transactions.JSON.transaction()]
        }

  @doc "A document with the partner's activity."
  @spec show(activity()) :: map()
  def show(activity) do
    transactions = activity.latest_transactions

    %{
      data: %{
        type: "activities",
        id: activity.partner_id,
        attributes: %{
          memberCount: activity.member_count,
          programs: Enum.map(activity.programs, &program/1)
        },
        relationships: %{
          latestTransactions: %{
            data: Enum.map(transactions, &%{type: "transactions", id: &1.public_id})
          }
        },
        links: %{self: ~p"/api/v1/activity"}
      },
      included:
        Enum.map(transactions, &Transactions.JSON.resource/1) ++
          Transactions.JSON.included_with_wallets(transactions)
    }
  end

  @doc "The net points of a program, as the activity and the platform's summary render them."
  @spec program(program_totals()) :: map()
  def program(totals) do
    %{
      name: totals.program.name,
      currency: totals.program.currency,
      earned: totals.earned,
      redeemed: totals.redeemed,
      outstanding: totals.outstanding
    }
  end
end
