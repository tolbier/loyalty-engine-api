defmodule LoyaltyEngine.Loyalty.UseCases.OpenWallet do
  @moduledoc """
  Use case that opens the wallet of a member, identified by their internal id.
  It joins the caller's transaction when there is one.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Loyalty.Ports.WalletOpener
  alias LoyaltyEngine.Loyalty.Wallet

  @doc """
  Opens the wallet through the `wallet_opener` configured for
  `LoyaltyEngine.Loyalty`. Returns `{:error, :wallet_exists}` when the member
  already has one.
  """
  @spec call(WalletOpener.member_id()) :: {:ok, Wallet.t()} | {:error, :wallet_exists}
  def call(member_id), do: wallet_opener().open(member_id)

  @spec wallet_opener() :: WalletOpener.t()
  defp wallet_opener, do: Config.fetch!(LoyaltyEngine.Loyalty, :wallet_opener)
end
