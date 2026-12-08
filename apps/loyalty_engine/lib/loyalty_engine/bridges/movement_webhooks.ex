defmodule LoyaltyEngine.Bridges.MovementWebhooks do
  @moduledoc """
  Implements the ledger's `MovementNotifier` port with the webhooks' facade
  (D62): each movement is recorded as an event for its partner's endpoint,
  in the movement's transaction. The ledger reaches it only through the
  configuration, so `Ledger` does not depend on `Webhooks`.
  """

  @behaviour LoyaltyEngine.Ledger.Ports.MovementNotifier

  alias LoyaltyEngine.Ledger.Transaction
  alias LoyaltyEngine.Webhooks

  @impl true
  @spec notify(Ecto.UUID.t(), Transaction.t()) :: :ok
  def notify(partner_id, transaction), do: Webhooks.record_movement(partner_id, transaction)
end
