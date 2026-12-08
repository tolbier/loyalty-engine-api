defmodule LoyaltyEngine.Webhooks.Ports.EventHistory do
  @moduledoc """
  Outbound port of `ReviewEvents`: it reads a partner's events with their
  attempts, and enqueues a failed event's redelivery (D62).
  """

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Webhooks.Event

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "A page of the partner's events, newest first, and their total."
  @callback list_events(Ecto.UUID.t(), Page.t()) :: Page.result(Event.t())

  @doc "The partner's event of a public id, with its attempts in order."
  @callback fetch_event(Ecto.UUID.t(), String.t()) :: {:ok, Event.t()} | {:error, :not_found}

  @doc """
  Sets the partner's failed event of a public id back to `pending` and
  enqueues a new delivery job for it, together.
  """
  @callback redeliver_event(Ecto.UUID.t(), String.t()) ::
              {:ok, Event.t()} | {:error, :not_found | :not_failed}
end
