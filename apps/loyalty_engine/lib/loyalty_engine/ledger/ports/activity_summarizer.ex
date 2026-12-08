defmodule LoyaltyEngine.Ledger.Ports.ActivitySummarizer do
  @moduledoc """
  Outbound port that summarizes a partner's activity for its dashboard (D50):
  the points totals of each program, with aggregate queries.
  """

  alias LoyaltyEngine.Ledger.Program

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
end
