defmodule LoyaltyEngine.Ledger.UseCases.Movements.EarnPoints do
  @moduledoc """
  Use case that earns points for a member's wallet in a program. It validates
  the request and leaves the atomic, idempotent movement to the store (D27,
  D28, D30).
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.MovementRequest
  alias LoyaltyEngine.Ledger.Ports.PointsMover
  alias LoyaltyEngine.Ledger.RequestFields
  alias LoyaltyEngine.Ledger.Transaction
  alias LoyaltyEngine.Ledger.UseCases.Movements.NotifiedMovement

  @typedoc "Why an earn fails."
  @type error :: {:invalid, MovementRequest.errors()} | PointsMover.earn_error()

  @doc "Earns through the `points_mover` configured for `LoyaltyEngine.Ledger`."
  @spec call(Ecto.UUID.t(), term(), RequestFields.actor(), NotifiedMovement.opts()) ::
          {:ok, Transaction.t()} | {:error, error()}
  def call(partner_id, attrs, actor \\ nil, opts \\ []) do
    with {:ok, request} <- RequestFields.put_actor(MovementRequest.parse(:earn, attrs), actor) do
      move = fn -> points_mover().earn(partner_id, request, Keyword.take(opts, [:load])) end
      NotifiedMovement.run(partner_id, move, opts)
    end
  end

  @spec points_mover() :: PointsMover.t()
  defp points_mover, do: Config.fetch!(LoyaltyEngine.Ledger, :points_mover)
end
