defmodule LoyaltyEngine.Loyalty.Ports.WalletLister do
  @moduledoc """
  Outbound port that lists wallets by member: the wallets of one member, one
  page at a time, and the wallets of several members at once. A member has
  one wallet today (D16); the contract does not depend on it.
  """

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Loyalty.Ports.WalletOpener
  alias LoyaltyEngine.Loyalty.Wallet

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Returns the wallets of the member with the public id, in a stable order by
  insertion, and their total number.
  """
  @callback list_by_member(WalletOpener.member_id(), Page.t()) :: Page.result(Wallet.t())

  @doc """
  Returns the wallets of each member, in a stable order by insertion. A member
  without wallets has no key.
  """
  @callback list_by_members([WalletOpener.member_id()]) ::
              %{WalletOpener.member_id() => [Wallet.t()]}
end
