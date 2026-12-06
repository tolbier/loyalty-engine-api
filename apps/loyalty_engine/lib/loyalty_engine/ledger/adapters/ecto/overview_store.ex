defmodule LoyaltyEngine.Ledger.Adapters.Ecto.OverviewStore do
  @moduledoc """
  Ecto store of the operator's views of the ledger (D49, D53), which
  implements the `LedgerOverview` port across every partner: no query here is
  scoped to one, so the partners' routes never reach it.
  """

  @behaviour LoyaltyEngine.Ledger.Ports.LedgerOverview

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Ledger.Adapters.Ecto.LedgerQueries
  alias LoyaltyEngine.Ledger.Ports.ActivitySummarizer
  alias LoyaltyEngine.Ledger.Program
  alias LoyaltyEngine.Ledger.Wallet

  @impl true
  @spec list_programs_by_partners([Ecto.UUID.t()]) :: %{Ecto.UUID.t() => [Program.t()]}
  def list_programs_by_partners(partner_ids) do
    from(p in Program, where: p.partner_id in ^partner_ids, order_by: p.id)
    |> Repo.all()
    |> Enum.group_by(& &1.partner_id)
  end

  @impl true
  @spec list_wallets_by_members([Wallet.member_id()]) :: %{Wallet.member_id() => [Wallet.t()]}
  def list_wallets_by_members(member_ids) do
    from(w in Wallet, where: w.member_id in ^member_ids, order_by: w.id)
    |> Repo.all()
    |> Repo.preload(accounts: LedgerQueries.accounts_with_program())
    |> Enum.group_by(& &1.member_id)
  end

  # Every program of every partner, summed as a partner's activity sums them.
  @impl true
  @spec platform_totals() :: [ActivitySummarizer.program_totals()]
  def platform_totals, do: Repo.all(LedgerQueries.program_totals())
end
