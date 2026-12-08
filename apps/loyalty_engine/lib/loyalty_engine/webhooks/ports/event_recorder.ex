defmodule LoyaltyEngine.Webhooks.Ports.EventRecorder do
  @moduledoc """
  Outbound port of `RecordMovement`: it records a movement's event and
  enqueues its delivery, in the transaction of the movement (D62).
  """

  alias LoyaltyEngine.Webhooks.Event

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Whether the partner has an enabled endpoint, so its movements notify."
  @callback enabled_endpoint?(Ecto.UUID.t()) :: boolean()

  @doc """
  Records the event and enqueues its delivery, both or neither. A movement
  already notified, such as a retried request, records nothing new.
  """
  @callback insert_event(Event.t()) :: :ok
end
