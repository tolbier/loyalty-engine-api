defmodule LoyaltyEngine.Ledger.UseCases.Movements.NotifiedMovement do
  @moduledoc """
  Runs a movement and its notification in one database transaction (D62):
  a rejected movement notifies nothing, and a notification that fails rolls
  the movement back.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Transaction, as: DatabaseTransaction
  alias LoyaltyEngine.Ledger.Ports.MovementNotifier
  alias LoyaltyEngine.Ledger.Transaction

  @doc "Moves through `move` and notifies the partner's movement it returns."
  @spec run(Ecto.UUID.t(), (-> {:ok, Transaction.t()} | {:error, reason})) ::
          {:ok, Transaction.t()} | {:error, reason}
        when reason: term()
  def run(partner_id, move) do
    DatabaseTransaction.run(fn ->
      with {:ok, transaction} <- move.() do
        :ok = movement_notifier().notify(partner_id, transaction)
        {:ok, transaction}
      end
    end)
  end

  @spec movement_notifier() :: MovementNotifier.t()
  defp movement_notifier, do: Config.fetch!(LoyaltyEngine.Ledger, :movement_notifier)
end
