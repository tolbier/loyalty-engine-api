defmodule LoyaltyEngineApi.DemoDeliveries.JSON do
  @moduledoc """
  Renders the demo receiver's deliveries as JSON:API `demoDeliveries`
  resources. The resource `id` is the one the receiver gave the delivery,
  since an event arrives once per attempt.
  """

  alias LoyaltyEngineApi.DemoReceiver.Inbox

  @doc "A document with the partner's deliveries, newest first."
  @spec index([Inbox.delivery()]) :: map()
  def index(deliveries), do: %{data: Enum.map(deliveries, &resource/1)}

  defp resource(delivery) do
    %{
      type: "demoDeliveries",
      id: delivery.id,
      attributes: %{
        webhookId: delivery.webhook_id,
        eventType: delivery.event_type,
        verified: delivery.verified,
        answeredWith: delivery.answered_with,
        receivedAt: delivery.received_at,
        payload: delivery.payload
      }
    }
  end
end
