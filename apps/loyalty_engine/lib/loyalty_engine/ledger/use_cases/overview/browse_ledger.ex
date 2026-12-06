defmodule LoyaltyEngine.Ledger.UseCases.Overview.BrowseLedger do
  @moduledoc """
  Use case of the operator's views of the ledger (D49): the programs of
  partners, the wallets of members across every partner's programs, and the
  points totals of the whole platform (D53), through the `LedgerOverview`
  port.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.Ports.ActivitySummarizer
  alias LoyaltyEngine.Ledger.Ports.LedgerOverview
  alias LoyaltyEngine.Ledger.Program
  alias LoyaltyEngine.Ledger.Wallet

  @doc "The programs of each given partner, `[]` for one without any."
  @spec programs_by_partners([Ecto.UUID.t()]) :: %{Ecto.UUID.t() => [Program.t()]}
  def programs_by_partners(partner_ids) do
    found = ledger_overview().list_programs_by_partners(partner_ids)
    Map.new(partner_ids, &{&1, Map.get(found, &1, [])})
  end

  @doc "The wallets of each given member with every program's accounts, `[]` for none."
  @spec wallets_by_members([Wallet.member_id()]) :: %{Wallet.member_id() => [Wallet.t()]}
  def wallets_by_members(member_ids) do
    found = ledger_overview().list_wallets_by_members(member_ids)
    Map.new(member_ids, &{&1, Map.get(found, &1, [])})
  end

  @doc "The net points of every program of every partner."
  @spec platform_totals() :: [ActivitySummarizer.program_totals()]
  def platform_totals, do: ledger_overview().platform_totals()

  @spec ledger_overview() :: LedgerOverview.t()
  defp ledger_overview, do: Config.fetch!(LoyaltyEngine.Ledger, :ledger_overview)
end
