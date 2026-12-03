defmodule LoyaltyEngine.Ledger.Discrepancy do
  @moduledoc """
  A difference that the reconciliation of the ledger finds (D34).

  - `:unbalanced_transaction`: the entries of the transaction `subject_id` sum
    to `actual` instead of zero in `currency`.
  - `:balance_mismatch`: the member account `subject_id` stores the balance
    `actual`, but its entries sum to `expected`.
  """

  @typedoc "What does not reconcile."
  @type kind :: :unbalanced_transaction | :balance_mismatch

  @type t :: %__MODULE__{
          kind: kind(),
          subject_id: Ecto.UUID.t() | nil,
          currency: String.t() | nil,
          expected: integer(),
          actual: integer()
        }

  @enforce_keys [:kind, :expected, :actual]
  defstruct [:kind, :subject_id, :currency, :expected, :actual]
end
