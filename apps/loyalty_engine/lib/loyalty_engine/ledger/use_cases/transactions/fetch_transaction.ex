defmodule LoyaltyEngine.Ledger.UseCases.Transactions.FetchTransaction do
  @moduledoc """
  Use case that fetches a transaction by its public id. An id that is not a
  UUID cannot name a transaction, so it is not found without a lookup.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.Ports.Transactions.TransactionFetcher
  alias LoyaltyEngine.Ledger.Transaction

  @doc "Fetches through the `ledger_store` configured for `LoyaltyEngine.Ledger`."
  @spec call(term()) :: {:ok, Transaction.t()} | {:error, :not_found}
  def call(public_id) do
    case Ecto.UUID.cast(public_id) do
      {:ok, uuid} -> ledger_store().fetch_transaction(uuid)
      :error -> {:error, :not_found}
    end
  end

  @spec ledger_store() :: TransactionFetcher.t()
  defp ledger_store, do: Config.fetch!(LoyaltyEngine.Ledger, :ledger_store)
end
