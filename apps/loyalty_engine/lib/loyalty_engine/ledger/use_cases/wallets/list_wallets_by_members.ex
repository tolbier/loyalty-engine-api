defmodule LoyaltyEngine.Ledger.UseCases.Wallets.ListWalletsByMembers do
  @moduledoc """
  Use case that returns the wallets of several members with one lookup, so a
  page of members can include their wallets without a query per member.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.Ports.WalletDirectory
  alias LoyaltyEngine.Ledger.Wallet

  @typedoc "The wallets of each member, by the member's public id."
  @type wallets_by_member :: %{Wallet.member_id() => [Wallet.t()]}

  @doc """
  Lists the wallets through the `wallet_directory` configured for
  `LoyaltyEngine.Ledger`. Every given member has a key, with an empty list
  when it has no wallets.
  """
  @spec call(Ecto.UUID.t(), [Wallet.member_id()]) :: wallets_by_member()
  def call(partner_id, member_ids) do
    found = wallet_directory().list_wallets_by_members(partner_id, member_ids)
    Map.new(member_ids, &{&1, Map.get(found, &1, [])})
  end

  @spec wallet_directory() :: WalletDirectory.t()
  defp wallet_directory, do: Config.fetch!(LoyaltyEngine.Ledger, :wallet_directory)
end
