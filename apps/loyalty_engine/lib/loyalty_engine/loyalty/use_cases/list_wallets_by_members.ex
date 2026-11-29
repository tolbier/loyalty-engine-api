defmodule LoyaltyEngine.Loyalty.UseCases.ListWalletsByMembers do
  @moduledoc """
  Use case that returns the wallets of several members with one lookup, so a
  page of members can include their wallets without a query per member.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Loyalty.Ports.WalletLister
  alias LoyaltyEngine.Loyalty.Ports.WalletOpener
  alias LoyaltyEngine.Loyalty.Wallet

  @typedoc "The wallets of each member, by the member's public id."
  @type wallets_by_member :: %{WalletOpener.member_id() => [Wallet.t()]}

  @doc """
  Lists the wallets through the `wallet_lister` configured for
  `LoyaltyEngine.Loyalty`. Every given member has a key, with an empty list
  when it has no wallets.
  """
  @spec call([WalletOpener.member_id()]) :: wallets_by_member()
  def call(member_ids) do
    found = wallet_lister().list_by_members(member_ids)
    Map.new(member_ids, &{&1, Map.get(found, &1, [])})
  end

  @spec wallet_lister() :: WalletLister.t()
  defp wallet_lister, do: Config.fetch!(LoyaltyEngine.Loyalty, :wallet_lister)
end
