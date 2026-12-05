defmodule LoyaltyEngine.Ledger.Ports.Activity.ActivitySummarizer do
  @moduledoc """
  Outbound port that summarizes a partner's activity for its dashboard (D50):
  the points totals of each program, with aggregate queries, and the latest
  transactions.
  """

  alias LoyaltyEngine.Ledger.Program
  alias LoyaltyEngine.Ledger.Transaction

  @typedoc """
  The net points of a program: `earned` less reversed earns, `redeemed` less
  reversed redemptions, and `outstanding`, the sum of its member balances.
  """
  @type program_totals :: %{
          program: Program.t(),
          earned: non_neg_integer(),
          redeemed: non_neg_integer(),
          outstanding: non_neg_integer()
        }

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "The totals of each of the partner's programs, in the order of creation."
  @callback totals_by_program(Ecto.UUID.t()) :: [program_totals()]

  @doc """
  The partner's latest transactions, newest first, at most the limit, loaded
  as the transaction ports return them.
  """
  @callback latest_transactions(Ecto.UUID.t(), pos_integer()) :: [Transaction.t()]
end
