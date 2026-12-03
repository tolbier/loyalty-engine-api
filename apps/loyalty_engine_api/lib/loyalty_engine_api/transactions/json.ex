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
    %{
      data: resource(transaction),
      included:
        Enum.map(member_accounts(transaction), &Accounts.JSON.resource(&1, &1.wallet.public_id))
    }
  end

  @doc "The path of a transaction."
  @spec path(String.t()) :: String.t()
  def path(public_id), do: ~p"/api/transactions/#{public_id}"

  defp resource(transaction) do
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
        reverses: %{data: reverses(transaction.reverses)}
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
end
