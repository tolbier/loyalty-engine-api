defmodule LoyaltyEngine.Ledger.UseCases.Movements.RedeemPoints do
  @moduledoc """
  Use case that redeems points of a member's wallet in a program. It validates
  the request and leaves the atomic, idempotent debit to the store, which
  rejects it when the balance does not cover it (D27, D28, D31).
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.MovementRequest
  alias LoyaltyEngine.Ledger.Ports.Movements.PointsRedeemer
  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "Why a redemption fails."
  @type error :: {:invalid, MovementRequest.errors()} | PointsRedeemer.error()

  @doc "Redeems through the `points_redeemer` configured for `LoyaltyEngine.Ledger`."
  @spec call(Ecto.UUID.t(), term()) :: {:ok, Transaction.t()} | {:error, error()}
  def call(partner_id, attrs) do
    with {:ok, request} <- MovementRequest.parse(:redeem, attrs) do
      points_redeemer().redeem(partner_id, request)
    end
  end

  @spec points_redeemer() :: PointsRedeemer.t()
  defp points_redeemer, do: Config.fetch!(LoyaltyEngine.Ledger, :points_redeemer)
end
