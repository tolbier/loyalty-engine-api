defmodule LoyaltyEngine.Ledger.UseCases.Wallets.FetchWallet do
  @moduledoc """
  Use case that fetches a wallet by public id. An id that is not a UUID cannot
  belong to a wallet, so it is not found without a lookup.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.PublicId
  alias LoyaltyEngine.Ledger.Ports.WalletDirectory
  alias LoyaltyEngine.Ledger.Wallet

  @doc "Fetches the wallet through the `wallet_directory` configured for `LoyaltyEngine.Ledger`."
  @spec call(Ecto.UUID.t(), term()) :: {:ok, Wallet.t()} | {:error, :not_found}
  def call(partner_id, public_id) do
    with {:ok, uuid} <- PublicId.cast(public_id), do: wallet_directory().fetch(partner_id, uuid)
  end

  @spec wallet_directory() :: WalletDirectory.t()
  defp wallet_directory, do: Config.fetch!(LoyaltyEngine.Ledger, :wallet_directory)
end
