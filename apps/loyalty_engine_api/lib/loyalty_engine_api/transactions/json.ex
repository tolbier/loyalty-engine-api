defmodule LoyaltyEngineApi.Transactions.JSON do
  @moduledoc """
  Renders ledger transactions as JSON:API `transactions` resources. The
  operation is the `kind` attribute, because JSON:API reserves `type`. The
  entries are an attribute, each with the public id of its account; the
  member accounts they touch are the `accounts` relationship, included with
  their current balance. A reversal has a `reverses` relationship.
  """

  use LoyaltyEngineApi, :verified_routes

  alias LoyaltyEngineApi.Accounts
  alias LoyaltyEngineApi.JsonApi.Pagination

  @typedoc "A transaction with its entries, their accounts, and the reversed transaction loaded."
  @type transaction :: %{
          :public_id => String.t(),
          :type => atom(),
          :reason => String.t() | nil,
          :external_reference => String.t() | nil,
          :inserted_at => DateTime.t(),
          :entries => [map()],
          :reverses => map() | nil,
          optional(atom()) => term()
        }

  @doc "A document with one transaction and its member accounts."
  @spec show(transaction()) :: map()
  def show(transaction) do
    %{data: resource(transaction), included: included(transaction)}
  end

  @doc "The member accounts of a transaction, to include in a document."
  @spec included(transaction()) :: [map()]
  def included(transaction) do
    Enum.map(member_accounts(transaction), &Accounts.JSON.resource(&1, &1.wallet.public_id))
  end

  @doc """
  A document with a page of a wallet's transactions, the member accounts they
  touch, once each, its pagination links, and the total.
  """
  @spec index(%{
          entries: [transaction()],
          total: non_neg_integer(),
          page: Pagination.page(),
          wallet_id: String.t()
        }) :: map()
  def index(%{entries: transactions, total: total, page: page, wallet_id: wallet_id}) do
    %{
      data: Enum.map(transactions, &resource/1),
      included: transactions |> Enum.flat_map(&included/1) |> Enum.uniq_by(& &1.id),
      links: Pagination.links(~p"/api/v1/wallets/#{wallet_id}/transactions", page, total),
      meta: Pagination.meta(total)
    }
  end

  @doc "The path of a transaction."
  @spec path(String.t()) :: String.t()
  def path(public_id), do: ~p"/api/v1/transactions/#{public_id}"

  @doc "The JSON:API resource of a transaction."
  @spec resource(transaction()) :: map()
  def resource(transaction) do
    %{
      type: "transactions",
      id: transaction.public_id,
      attributes: %{
        kind: transaction.type,
        reason: transaction.reason,
        externalReference: transaction.external_reference,
        insertedAt: transaction.inserted_at,
        entries: Enum.map(transaction.entries, &entry/1)
      },
      relationships: %{
        accounts: %{data: Enum.map(member_accounts(transaction), &Accounts.JSON.identifier/1)},
        reverses: %{data: reverses(transaction.reverses)},
        actor: %{data: actor(transaction)}
      },
      links: %{self: path(transaction.public_id)}
    }
  end

  defp entry(entry) do
    %{
      account: entry.account.public_id,
      currency: entry.account.program.currency,
      amount: entry.amount
    }
  end

  defp member_accounts(transaction) do
    for %{account: %{wallet: %{}} = account} <- transaction.entries, do: account
  end

  defp reverses(nil), do: nil
  defp reverses(original), do: %{type: "transactions", id: original.public_id}

  # Who recorded it (D52); none for transactions recorded before step 7.17.
  defp actor(%{acted_by_user_id: id}) when is_binary(id), do: %{type: "users", id: id}
  defp actor(%{acted_by_api_key_id: id}) when is_binary(id), do: %{type: "apiKeys", id: id}
  defp actor(_transaction), do: nil
end
