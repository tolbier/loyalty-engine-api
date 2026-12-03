defmodule LoyaltyEngine.Ledger.UseCases.Movements.EarnPoints do
  @moduledoc """
  Use case that earns points for a member's wallet in a program. It validates
  the request and leaves the atomic, idempotent movement to the store (D27,
  D28, D30).
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.MovementRequest
  alias LoyaltyEngine.Ledger.Ports.Movements.PointsEarner
  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "Why an earn fails."
  @type error :: {:invalid, MovementRequest.errors()} | PointsEarner.error()

  @doc "Earns through the `ledger_store` configured for `LoyaltyEngine.Ledger`."
  @spec call(term()) :: {:ok, Transaction.t()} | {:error, error()}
  def call(attrs) do
    with {:ok, request} <- MovementRequest.parse(:earn, attrs) do
      ledger_store().earn(request)
    end
  end

  @spec ledger_store() :: PointsEarner.t()
  defp ledger_store, do: Config.fetch!(LoyaltyEngine.Ledger, :ledger_store)
end
