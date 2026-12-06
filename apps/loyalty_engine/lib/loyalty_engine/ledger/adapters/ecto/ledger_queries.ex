defmodule LoyaltyEngine.Ledger.Adapters.Ecto.LedgerQueries do
  @moduledoc """
  Ecto queries that several stores of the ledger share: the points totals of
  programs (D50, D53) and the accounts with their program.
  """

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Ledger.Account
  alias LoyaltyEngine.Ledger.Entry
  alias LoyaltyEngine.Ledger.Program

  @doc """
  The net points of every program, one row each in the order of creation:
  `earned` and `redeemed`, the sums of the entries of its issuance and
  redemption accounts, net of reversals, and `outstanding`, the sum of its
  member balances.
  """
  @spec program_totals() :: Ecto.Query.t()
  def program_totals do
    moved =
      from e in Entry,
        group_by: e.account_id,
        select: %{account_id: e.account_id, sum: sum(e.amount)}

    from(p in Program,
      join: a in Account,
      on: a.program_id == p.id,
      left_join: m in subquery(moved),
      on: m.account_id == a.id,
      group_by: p.id,
      order_by: p.id,
      select: %{
        program: p,
        earned:
          type(
            fragment("-COALESCE(SUM(?) FILTER (WHERE ? = 'issuance'), 0)", m.sum, a.kind),
            :integer
          ),
        redeemed:
          type(
            fragment("COALESCE(SUM(?) FILTER (WHERE ? = 'redemption'), 0)", m.sum, a.kind),
            :integer
          ),
        outstanding: type(coalesce(sum(a.balance), 0), :integer)
      }
    )
  end

  @doc "Every account, in the order of its id, with its program joined and preloaded."
  @spec accounts_with_program() :: Ecto.Query.t()
  def accounts_with_program do
    from a in Account,
      join: p in Program,
      on: p.id == a.program_id,
      order_by: a.id,
      preload: [program: p]
  end
end
