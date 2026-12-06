defmodule LoyaltyEngine.Ledger.Ports.LedgerOverview do
  @moduledoc """
  Outbound port of the operator's views of the ledger (D49, D53), across every
  partner: the programs of partners, the wallets of members with the accounts
  of every program, and the points totals of every program.
  """

  alias LoyaltyEngine.Ledger.Ports.ActivitySummarizer
  alias LoyaltyEngine.Ledger.Program
  alias LoyaltyEngine.Ledger.Wallet

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Returns the programs of each given partner that has any, in the order of creation."
  @callback list_programs_by_partners([Ecto.UUID.t()]) :: %{Ecto.UUID.t() => [Program.t()]}

  @doc """
  Returns the wallets of each given member that has any, each with the
  accounts of every program, with their program.
  """
  @callback list_wallets_by_members([Wallet.member_id()]) :: %{Wallet.member_id() => [Wallet.t()]}

  @doc "The totals of every program, as a partner's activity sums them, in the order of creation."
  @callback platform_totals() :: [ActivitySummarizer.program_totals()]
end
