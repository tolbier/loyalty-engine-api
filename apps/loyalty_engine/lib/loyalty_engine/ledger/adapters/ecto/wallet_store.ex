defmodule LoyaltyEngine.Ledger.Adapters.Ecto.WalletStore do
  @moduledoc """
  Ecto store of wallets, which implements the `WalletOpener`, `WalletFetcher`,
  and `WalletLister` ports. It translates the unique `member_id` index into
  `{:error, :wallet_exists}` and lists wallets in the order of insertion. Every
  wallet it returns has its accounts loaded, with their program.
  """

  @behaviour LoyaltyEngine.Ledger.Ports.Wallets.WalletOpener
  @behaviour LoyaltyEngine.Ledger.Ports.Wallets.WalletFetcher
  @behaviour LoyaltyEngine.Ledger.Ports.Wallets.WalletLister

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Ledger.Wallet

  @accounts [accounts: :program]

  @impl true
  @spec open(Wallet.member_id()) :: {:ok, Wallet.t()} | {:error, :wallet_exists}
  def open(member_id) do
    case Repo.insert(Wallet.open_changeset(member_id)) do
      {:ok, wallet} -> {:ok, %{wallet | accounts: []}}
      {:error, %Ecto.Changeset{errors: [member_id: _unique]}} -> {:error, :wallet_exists}
    end
  end

  @impl true
  @spec fetch(Ecto.UUID.t()) :: {:ok, Wallet.t()} | {:error, :not_found}
  def fetch(public_id) do
    case Repo.get_by(Wallet, public_id: public_id) do
      %Wallet{} = wallet -> {:ok, Repo.preload(wallet, @accounts)}
      nil -> {:error, :not_found}
    end
  end

  @impl true
  @spec list_by_member(Wallet.member_id(), Page.t()) :: Page.result(Wallet.t())
  def list_by_member(member_id, page) do
    query = from w in Wallet, where: w.member_id == ^member_id

    entries =
      from(w in query, order_by: w.id, limit: ^page.size, offset: ^Page.offset(page))
      |> Repo.all()
      |> Repo.preload(@accounts)

    %{entries: entries, total: Repo.aggregate(query, :count)}
  end

  @impl true
  @spec list_by_members([Wallet.member_id()]) ::
          %{Wallet.member_id() => [Wallet.t()]}
  def list_by_members(member_ids) do
    from(w in Wallet, where: w.member_id in ^member_ids, order_by: w.id)
    |> Repo.all()
    |> Repo.preload(@accounts)
    |> Enum.group_by(& &1.member_id)
  end
end
