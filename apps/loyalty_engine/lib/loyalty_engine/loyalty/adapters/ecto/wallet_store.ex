defmodule LoyaltyEngine.Loyalty.Adapters.Ecto.WalletStore do
  @moduledoc """
  Ecto store of wallets, which implements the `WalletOpener`, `WalletFetcher`,
  and `WalletLister` ports. It translates the unique `member_id` index into
  `{:error, :wallet_exists}` and lists wallets in the order of insertion.
  """

  @behaviour LoyaltyEngine.Loyalty.Ports.WalletOpener
  @behaviour LoyaltyEngine.Loyalty.Ports.WalletFetcher
  @behaviour LoyaltyEngine.Loyalty.Ports.WalletLister

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Infrastructure.Page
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
  @spec fetch(Ecto.UUID.t()) :: {:ok, Wallet.t()} | {:error, :not_found}
  def fetch(public_id) do
    case Repo.get_by(Wallet, public_id: public_id) do
      %Wallet{} = wallet -> {:ok, wallet}
      nil -> {:error, :not_found}
    end
  end

  @impl true
  @spec list_by_member(WalletOpener.member_id(), Page.t()) :: Page.result(Wallet.t())
  def list_by_member(member_id, page) do
    query = from w in Wallet, where: w.member_id == ^member_id

    entries =
      Repo.all(from w in query, order_by: w.id, limit: ^page.size, offset: ^Page.offset(page))

    %{entries: entries, total: Repo.aggregate(query, :count)}
  end

  @impl true
  @spec list_by_members([WalletOpener.member_id()]) ::
          %{WalletOpener.member_id() => [Wallet.t()]}
  def list_by_members(member_ids) do
    from(w in Wallet, where: w.member_id in ^member_ids, order_by: w.id)
    |> Repo.all()
    |> Enum.group_by(& &1.member_id)
  end
end
