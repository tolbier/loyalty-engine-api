defmodule LoyaltyEngine.Webhooks.Ports.DeliveryLog do
  @moduledoc """
  Outbound port of `DeliverEvent`: it reads an event with its partner's
  endpoint, and records each attempt with the event's new status (D62).
  """

  alias LoyaltyEngine.Webhooks.Attempt
  alias LoyaltyEngine.Webhooks.Endpoint
  alias LoyaltyEngine.Webhooks.Event

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "The event of an id and its partner's endpoint, or `{:error, :not_found}`."
  @callback fetch_delivery(pos_integer()) ::
              {:ok, Event.t(), Endpoint.t()} | {:error, :not_found}

  @doc """
  Appends the attempt, numbered after the event's previous ones, and sets the
  event's status, together, under the event's lock; a `delivered` event stays
  delivered, since an attempt that overlapped the one that delivered it may
  end after it.
  """
  @callback record_attempt(Event.t(), Attempt.t(), Event.status()) :: :ok
end
