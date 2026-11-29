defmodule LoyaltyEngine.Loyalty.Adapters.Ecto.WalletStore do
  @moduledoc """
  Ecto store of wallets, which implements the `WalletOpener` port. It
  translates the unique `member_id` index into `{:error, :wallet_exists}`.
  """

  @behaviour LoyaltyEngine.Loyalty.Ports.WalletOpener

  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Loyalty.Ports.WalletOpener
  alias LoyaltyEngine.Loyalty.Wallet

  @impl true
  @spec open(WalletOpener.member_id()) :: {:ok, Wallet.t()} | {:error, :wallet_exists}
  def open(member_id) do
    case Repo.insert(Wallet.open_changeset(member_id)) do
      {:ok, wallet} -> {:ok, wallet}
      {:error, %Ecto.Changeset{errors: [member_id: _unique]}} -> {:error, :wallet_exists}
    end
  end
end
