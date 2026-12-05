defmodule LoyaltyEngine.Ledger.Ports.Transactions.TransactionFetcher do
  @moduledoc """
  Outbound port that fetches a transaction by its public id, with the
  transaction it reverses and its entries, each with its account, its program,
  and its wallet.
  """

  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Fetches a transaction, or returns `{:error, :not_found}`."
  @callback fetch_transaction(Ecto.UUID.t(), Ecto.UUID.t()) ::
              {:ok, Transaction.t()} | {:error, :not_found}
end
