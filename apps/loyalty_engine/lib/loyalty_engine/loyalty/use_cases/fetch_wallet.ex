defmodule LoyaltyEngine.Loyalty.UseCases.FetchWallet do
  @moduledoc """
  Use case that fetches a wallet by public id. An id that is not a UUID cannot
  belong to a wallet, so it is not found without a lookup.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.PublicId
  alias LoyaltyEngine.Loyalty.Ports.WalletFetcher
  alias LoyaltyEngine.Loyalty.Wallet

  @doc "Fetches the wallet through the `wallet_store` configured for `LoyaltyEngine.Loyalty`."
  @spec call(term()) :: {:ok, Wallet.t()} | {:error, :not_found}
  def call(public_id) do
    with {:ok, uuid} <- PublicId.cast(public_id), do: wallet_store().fetch(uuid)
  end

  @spec wallet_store() :: WalletFetcher.t()
  defp wallet_store, do: Config.fetch!(LoyaltyEngine.Loyalty, :wallet_store)
end
