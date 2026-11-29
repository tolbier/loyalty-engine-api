defmodule LoyaltyEngine.Loyalty.UseCases.FetchWallet do
  @moduledoc """
  Use case that fetches a wallet by public id. An id that is not a UUID cannot
  belong to a wallet, so it is not found without a lookup.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Loyalty.Ports.WalletFetcher
  alias LoyaltyEngine.Loyalty.Wallet

  @doc "Fetches the wallet through the `wallet_fetcher` configured for `LoyaltyEngine.Loyalty`."
  @spec call(term()) :: {:ok, Wallet.t()} | {:error, :not_found}
  def call(public_id) do
    case Ecto.UUID.cast(public_id) do
      {:ok, uuid} -> wallet_fetcher().fetch(uuid)
      :error -> {:error, :not_found}
    end
  end

  @spec wallet_fetcher() :: WalletFetcher.t()
  defp wallet_fetcher, do: Config.fetch!(LoyaltyEngine.Loyalty, :wallet_fetcher)
end
