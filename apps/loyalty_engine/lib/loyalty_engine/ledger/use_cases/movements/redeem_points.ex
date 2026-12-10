defmodule LoyaltyEngine.Ledger.UseCases.Movements.RedeemPoints do
  @moduledoc """
  Use case that redeems points of a member's wallet in a program. It validates
  the request and leaves the atomic, idempotent debit to the store, which
  rejects it when the balance does not cover it (D27, D28, D31).
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.MovementRequest
  alias LoyaltyEngine.Ledger.Ports.PointsMover
  alias LoyaltyEngine.Ledger.RequestFields
  alias LoyaltyEngine.Ledger.Transaction
  alias LoyaltyEngine.Ledger.UseCases.Movements.NotifiedMovement

  @typedoc "Why a redemption fails."
  @type error :: {:invalid, MovementRequest.errors()} | PointsMover.redeem_error()

  @doc "Redeems through the `points_mover` configured for `LoyaltyEngine.Ledger`."
  @spec call(Ecto.UUID.t(), term(), RequestFields.actor(), NotifiedMovement.opts()) ::
          {:ok, Transaction.t()} | {:error, error()}
  def call(partner_id, attrs, actor \\ nil, opts \\ []) do
    with {:ok, request} <- RequestFields.put_actor(MovementRequest.parse(:redeem, attrs), actor) do
      move = fn -> points_mover().redeem(partner_id, request, Keyword.take(opts, [:load])) end
      NotifiedMovement.run(partner_id, move, opts)
    end
  end

  @spec points_mover() :: PointsMover.t()
  defp points_mover, do: Config.fetch!(LoyaltyEngine.Ledger, :points_mover)
end
