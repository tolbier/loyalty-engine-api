defmodule LoyaltyEngine.Ledger.Ports.MovementNotifier do
  @moduledoc """
  Outbound port of the use cases that move points: it tells whoever listens
  that a movement was recorded, such as the partner's webhooks (D62). It runs
  in the movement's database transaction, so what it records commits or rolls
  back with the movement. A retried request with the same idempotency key
  notifies its stored transaction again, so the notifier records it once.
  """

  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Notifies the partner's earn, redemption, or reversal, with its entries loaded."
  @callback notify(partner_id :: Ecto.UUID.t(), Transaction.t()) :: :ok
end
