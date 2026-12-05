defmodule LoyaltyEngine.Ledger.UseCases.Overview.BrowseLedger do
  @moduledoc """
  Use case of the operator's views of the ledger (D49): the programs of
  partners, the wallets of members across every partner's programs, and the
  points totals of the whole platform (D53).
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.Ports.Activity.ActivitySummarizer
  alias LoyaltyEngine.Ledger.Ports.Overview.PlatformSummarizer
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

  @doc "The net points of every program of every partner, through the `platform_summarizer`."
  @spec platform_totals() :: [ActivitySummarizer.program_totals()]
  def platform_totals, do: platform_summarizer().platform_totals()

  @spec platform_summarizer() :: PlatformSummarizer.t()
  defp platform_summarizer, do: Config.fetch!(LoyaltyEngine.Ledger, :platform_summarizer)

  @spec program_overview() :: ProgramOverview.t()
  defp program_overview, do: Config.fetch!(LoyaltyEngine.Ledger, :program_overview)

  @spec wallet_overview() :: WalletOverview.t()
  defp wallet_overview, do: Config.fetch!(LoyaltyEngine.Ledger, :wallet_overview)
end
