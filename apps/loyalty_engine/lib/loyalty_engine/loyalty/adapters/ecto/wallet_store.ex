defmodule LoyaltyEngine.Loyalty.Adapters.Ecto.WalletStore do
  @moduledoc """
  Ecto store of wallets, which implements the `WalletOpener` and `WalletFetcher`
  ports. It translates the unique `member_id` index into
  `{:error, :wallet_exists}`.
  """

  @behaviour LoyaltyEngine.Loyalty.Ports.WalletOpener
  @behaviour LoyaltyEngine.Loyalty.Ports.WalletFetcher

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

  @impl true
  @spec fetch_by_member(WalletOpener.member_id()) :: {:ok, Wallet.t()} | {:error, :not_found}
  def fetch_by_member(member_id) do
    case Repo.get_by(Wallet, member_id: member_id) do
      %Wallet{} = wallet -> {:ok, wallet}
      nil -> {:error, :not_found}
    end
  end
end
