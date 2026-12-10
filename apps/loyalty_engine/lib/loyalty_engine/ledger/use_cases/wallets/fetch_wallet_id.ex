defmodule LoyaltyEngine.Ledger.UseCases.Wallets.FetchWalletId do
  @moduledoc """
  Use case that looks up the public id of a member's wallet, for a caller that
  moves its points and needs none of its accounts.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.Ports.WalletDirectory
  alias LoyaltyEngine.Ledger.Wallet

  @doc "Looks it up through the `wallet_directory` configured for `LoyaltyEngine.Ledger`."
  @spec call(Wallet.member_id()) :: {:ok, Ecto.UUID.t()} | {:error, :not_found}
  def call(member_id), do: wallet_directory().fetch_id(member_id)

  @spec wallet_directory() :: WalletDirectory.t()
  defp wallet_directory, do: Config.fetch!(LoyaltyEngine.Ledger, :wallet_directory)
end
