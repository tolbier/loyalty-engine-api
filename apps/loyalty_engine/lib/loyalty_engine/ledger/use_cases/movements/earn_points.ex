defmodule LoyaltyEngine.Ledger.UseCases.Movements.EarnPoints do
  @moduledoc """
  Use case that earns points for a member's wallet in a program. It validates
  the request and leaves the atomic, idempotent movement to the store (D27,
  D28, D30).
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.MovementRequest
  alias LoyaltyEngine.Ledger.Ports.Movements.PointsEarner
  alias LoyaltyEngine.Ledger.RequestFields
  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "Why an earn fails."
  @type error :: {:invalid, MovementRequest.errors()} | PointsEarner.error()

  @doc "Earns through the `points_earner` configured for `LoyaltyEngine.Ledger`."
  @spec call(Ecto.UUID.t(), term(), RequestFields.actor()) ::
          {:ok, Transaction.t()} | {:error, error()}
  def call(partner_id, attrs, actor \\ nil) do
    with {:ok, request} <- RequestFields.put_actor(MovementRequest.parse(:earn, attrs), actor) do
      points_earner().earn(partner_id, request)
    end
  end

  @spec points_earner() :: PointsEarner.t()
  defp points_earner, do: Config.fetch!(LoyaltyEngine.Ledger, :points_earner)
end
