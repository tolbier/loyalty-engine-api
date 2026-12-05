defmodule LoyaltyEngine.Ledger.UseCases.Transactions.FetchTransaction do
  @moduledoc """
  Use case that fetches a transaction by its public id. An id that is not a
  UUID cannot name a transaction, so it is not found without a lookup.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.Ports.Transactions.TransactionFetcher
  alias LoyaltyEngine.Ledger.Transaction

  @doc "Fetches through the `transaction_fetcher` configured for `LoyaltyEngine.Ledger`."
  @spec call(Ecto.UUID.t(), term()) :: {:ok, Transaction.t()} | {:error, :not_found}
  def call(partner_id, public_id) do
    case Ecto.UUID.cast(public_id) do
      {:ok, uuid} -> transaction_fetcher().fetch_transaction(partner_id, uuid)
      :error -> {:error, :not_found}
    end
  end

  @spec transaction_fetcher() :: TransactionFetcher.t()
  defp transaction_fetcher, do: Config.fetch!(LoyaltyEngine.Ledger, :transaction_fetcher)
end
