defmodule LoyaltyEngine.Ledger.Adapters.Ecto.WalletStore do
  @moduledoc """
  Ecto store of wallets, which implements the `WalletOpener` and
  `WalletDirectory` ports. It translates the unique `member_id` index into
  `{:error, :wallet_exists}` and lists wallets in the order of insertion. A
  wallet is global, as its member is; every wallet it returns for a partner
  has loaded only the accounts of that partner's programs, with their program
  (D45).
  """

  @behaviour LoyaltyEngine.Ledger.Ports.WalletDirectory
  @behaviour LoyaltyEngine.Ledger.Ports.WalletOpener

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Ledger.Adapters.Ecto.LedgerQueries
  alias LoyaltyEngine.Ledger.Wallet

  @impl true
  @spec open(Wallet.member_id()) :: {:ok, Wallet.t()} | {:error, :wallet_exists}
  def open(member_id) do
    case Repo.insert(Wallet.open_changeset(member_id)) do
      {:ok, wallet} -> {:ok, %{wallet | accounts: []}}
      {:error, %Ecto.Changeset{errors: [member_id: _unique]}} -> {:error, :wallet_exists}
    end
  end

  @impl true
  @spec fetch(Ecto.UUID.t(), Ecto.UUID.t()) :: {:ok, Wallet.t()} | {:error, :not_found}
  def fetch(partner_id, public_id) do
    case Repo.get_by(Wallet, public_id: public_id) do
      %Wallet{} = wallet -> {:ok, Repo.preload(wallet, accounts(partner_id))}
      nil -> {:error, :not_found}
    end
  end

  @impl true
  @spec fetch_id(Wallet.member_id()) :: {:ok, Ecto.UUID.t()} | {:error, :not_found}
  def fetch_id(member_id) do
    case Repo.one(from w in Wallet, where: w.member_id == ^member_id, select: w.public_id) do
      nil -> {:error, :not_found}
      public_id -> {:ok, public_id}
    end
  end

  @impl true
  @spec list_wallets_by_member(Ecto.UUID.t(), Wallet.member_id(), Page.t()) ::
          Page.result(Wallet.t())
  def list_wallets_by_member(partner_id, member_id, page) do
    query = from w in Wallet, where: w.member_id == ^member_id

    entries =
      from(w in query, order_by: w.id, limit: ^page.size, offset: ^Page.offset(page))
      |> Repo.all()
      |> Repo.preload(accounts(partner_id))

    %{entries: entries, total: Repo.aggregate(query, :count)}
  end

  @impl true
  @spec list_wallets_by_members(Ecto.UUID.t(), [Wallet.member_id()]) ::
          %{Wallet.member_id() => [Wallet.t()]}
  def list_wallets_by_members(partner_id, member_ids) do
    from(w in Wallet, where: w.member_id in ^member_ids, order_by: w.id)
    |> Repo.all()
    |> Repo.preload(accounts(partner_id))
    |> Enum.group_by(& &1.member_id)
  end

  # The accounts of the partner's programs, in the order of their id, each
  # with its program.
  defp accounts(partner_id) do
    query =
      from [a, p] in LedgerQueries.accounts_with_program(), where: p.partner_id == ^partner_id

    [accounts: query]
  end
end
