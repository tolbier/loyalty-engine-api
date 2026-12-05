defmodule LoyaltyEngine.Ledger.Ports.Movements.PointsEarner do
  @moduledoc """
  Outbound port that earns points (D27, D28).

  `earn/1` owns its database transaction. In it, it opens the member's account
  in the program when it does not exist, records an `:earn` transaction with
  an entry out of the program's issuance account and one into the member
  account, and adds the amount to the member account's balance: all of it, or
  nothing. The transaction is recorded under its idempotency key first; when
  the key already exists, nothing is written, and the stored transaction is
  returned if its fingerprint matches.
  """

  alias LoyaltyEngine.Ledger.MovementRequest
  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "A module that implements this port."
  @type t :: module()

  @typedoc "Why an earn fails."
  @type error :: :wallet_not_found | :program_not_found | :idempotency_key_reused

  @doc """
  Earns points in the partner's program of the request's currency, or
  returns `{:error, :program_not_found}` when the partner has none. It returns
  the transaction already earned under the key, or earns.
  """
  @callback earn(Ecto.UUID.t(), MovementRequest.t()) :: {:ok, Transaction.t()} | {:error, error()}
end
