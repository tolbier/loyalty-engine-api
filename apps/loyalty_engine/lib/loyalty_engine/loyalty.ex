defmodule LoyaltyEngine.Loyalty do
  @moduledoc """
  Public facade of the loyalty context, which owns the members' wallets and,
  from section 6, their points movements.
  """

  # Loyalty depends on no other context.
  use Boundary, deps: [LoyaltyEngine.Infrastructure], exports: [Wallet]

  alias LoyaltyEngine.Loyalty.Ports.WalletOpener
  alias LoyaltyEngine.Loyalty.UseCases.FetchWallet
  alias LoyaltyEngine.Loyalty.UseCases.OpenWallet
  alias LoyaltyEngine.Loyalty.Wallet

  @doc """
  Opens the wallet of the member with the given internal id. It joins the
  caller's transaction when there is one.
  """
  @spec open_wallet(WalletOpener.member_id()) :: {:ok, Wallet.t()} | {:error, :wallet_exists}
  defdelegate open_wallet(member_id), to: OpenWallet, as: :call

  @doc """
  Fetches the wallet of the member with the given internal id, or returns
  `{:error, :not_found}`.
  """
  @spec fetch_wallet(WalletOpener.member_id()) :: {:ok, Wallet.t()} | {:error, :not_found}
  defdelegate fetch_wallet(member_id), to: FetchWallet, as: :call
end
