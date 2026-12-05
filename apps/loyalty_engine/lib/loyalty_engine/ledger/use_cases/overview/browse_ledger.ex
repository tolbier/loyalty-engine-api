defmodule LoyaltyEngine.Ledger.UseCases.Overview.BrowseLedger do
  @moduledoc """
  Use case of the operator's views of the ledger (D49): the programs of
  partners and the wallets of members across every partner's programs.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.Ports.Overview.ProgramOverview
  alias LoyaltyEngine.Ledger.Ports.Overview.WalletOverview
  alias LoyaltyEngine.Ledger.Program
  alias LoyaltyEngine.Ledger.Wallet

  @doc "The programs of each given partner, `[]` for one without any."
  @spec programs_by_partners([Ecto.UUID.t()]) :: %{Ecto.UUID.t() => [Program.t()]}
  def programs_by_partners(partner_ids) do
    found = program_overview().list_by_partners(partner_ids)
    Map.new(partner_ids, &{&1, Map.get(found, &1, [])})
  end

  @doc "The wallets of each given member with every program's accounts, `[]` for none."
  @spec wallets_by_members([Wallet.member_id()]) :: %{Wallet.member_id() => [Wallet.t()]}
  def wallets_by_members(member_ids) do
    found = wallet_overview().list_by_members_in_every_program(member_ids)
    Map.new(member_ids, &{&1, Map.get(found, &1, [])})
  end

  @spec program_overview() :: ProgramOverview.t()
  defp program_overview, do: Config.fetch!(LoyaltyEngine.Ledger, :program_overview)

  @spec wallet_overview() :: WalletOverview.t()
  defp wallet_overview, do: Config.fetch!(LoyaltyEngine.Ledger, :wallet_overview)
end
