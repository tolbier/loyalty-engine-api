defmodule LoyaltyEngine.Ledger.Ports.Movements.TransactionReverser do
  @moduledoc """
  Outbound port that reverses a transaction with a compensating one (D32).

  `reverse/1` owns its database transaction. In it, it records a `:reversal`
  transaction that refers to the original and gives a reason, with the
  original's entries with opposite signs, and changes the member balances
  accordingly, in ascending account id: a credit, or a conditional debit that
  rejects the reversal when the points were already spent. The original is
  never changed. A transaction is reversed at most once, and a reversal is not
  reversible. Retries follow the idempotency key, as in `PointsEarner`.
  """

  alias LoyaltyEngine.Ledger.ReversalRequest
  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "A module that implements this port."
  @type t :: module()

  @typedoc "Why a reversal fails."
  @type error ::
          :transaction_not_found
          | :unknown_reason
          | :not_reversible
          | :already_reversed
          | :idempotency_key_reused
          | :insufficient_balance

  @doc "Reverses a transaction, or returns the reversal already recorded under the key."
  @callback reverse(Ecto.UUID.t(), ReversalRequest.t()) ::
              {:ok, Transaction.t()} | {:error, error()}
end
