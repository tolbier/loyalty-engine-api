defmodule LoyaltyEngine.Ledger.Ports.Overview.WalletOverview do
  @moduledoc """
  Outbound port of the operator's views (D49) that reads members' wallets
  with the accounts of every partner's programs.
  """

  alias LoyaltyEngine.Ledger.Wallet

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Returns the wallets of each given member that has any, each with the
  accounts of every program, with their program.
  """
  @callback list_by_members_in_every_program([Wallet.member_id()]) ::
              %{Wallet.member_id() => [Wallet.t()]}
end
