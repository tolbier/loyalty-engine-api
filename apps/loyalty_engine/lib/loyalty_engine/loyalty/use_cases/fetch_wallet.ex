defmodule LoyaltyEngine.Loyalty.UseCases.FetchWallet do
  @moduledoc "Use case that fetches the wallet of a member by internal id."

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Loyalty.Ports.WalletFetcher
  alias LoyaltyEngine.Loyalty.Ports.WalletOpener
  alias LoyaltyEngine.Loyalty.Wallet

  @doc "Fetches the wallet through the `wallet_fetcher` configured for `LoyaltyEngine.Loyalty`."
  @spec call(WalletOpener.member_id()) :: {:ok, Wallet.t()} | {:error, :not_found}
  def call(member_id), do: wallet_fetcher().fetch_by_member(member_id)

  @spec wallet_fetcher() :: WalletFetcher.t()
  defp wallet_fetcher, do: Config.fetch!(LoyaltyEngine.Loyalty, :wallet_fetcher)
end
