defmodule LoyaltyEngine.Ledger.Ports.Movements.PointsRedeemer do
  @moduledoc """
  Outbound port that redeems points (D27, D28).

  `redeem/1` owns its database transaction. In it, it records a `:redeem`
  transaction with an entry out of the member's account in the program and
  one into the program's redemption account, and subtracts the amount from the
  member balance with one conditional update, only where the balance covers it.
  When it does not, nothing is stored and the result is
  `{:error, :insufficient_balance}`. Retries follow the idempotency key, as in
  `PointsEarner`.
  """

  alias LoyaltyEngine.Ledger.MovementRequest
  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "A module that implements this port."
  @type t :: module()

  @typedoc "Why a redemption fails."
  @type error ::
          :wallet_not_found | :program_not_found | :idempotency_key_reused | :insufficient_balance

  @doc "Redeems points, or returns the transaction already redeemed under the key."
  @callback redeem(Ecto.UUID.t(), MovementRequest.t()) ::
              {:ok, Transaction.t()} | {:error, error()}
end
