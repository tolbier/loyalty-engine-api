defmodule LoyaltyEngine.Ledger.UseCases.Wallets.OpenWallet do
  @moduledoc """
  Use case that opens the wallet of a member, identified by their public id.
  It joins the caller's transaction when there is one.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.Ports.Wallets.WalletOpener
  alias LoyaltyEngine.Ledger.Wallet

  @doc """
  Opens the wallet through the `wallet_opener` configured for
  `LoyaltyEngine.Ledger`. Returns `{:error, :wallet_exists}` when the member
  already has one.
  """
  @spec call(Wallet.member_id()) :: {:ok, Wallet.t()} | {:error, :wallet_exists}
  def call(member_id), do: wallet_opener().open(member_id)

  @spec wallet_opener() :: WalletOpener.t()
  defp wallet_opener, do: Config.fetch!(LoyaltyEngine.Ledger, :wallet_opener)
end
