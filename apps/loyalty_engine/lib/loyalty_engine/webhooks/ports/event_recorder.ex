defmodule LoyaltyEngine.Webhooks.Ports.EventRecorder do
  @moduledoc """
  Outbound port of `RecordEvent`: it records an event and enqueues its
  delivery, in the transaction of what it notifies (D62).
  """

  alias LoyaltyEngine.Webhooks.Event

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Records the event and enqueues its delivery, both or neither. A movement
  or an import already notified, such as by a retried request, records nothing
  new.
  """
  @callback insert_event(Event.t()) :: :ok
end
