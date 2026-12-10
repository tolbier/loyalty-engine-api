defmodule LoyaltyEngineApi.WebhookEvents.JSON do
  @moduledoc """
  Renders a partner's webhook events as JSON:API `webhookEvents` resources
  (D62). The event's type is the `eventType` attribute, because JSON:API
  reserves `type`. One event shown alone also has its payload, as every
  attempt sends it, and its attempts.
  """

  use LoyaltyEngineApi, :verified_routes

  alias LoyaltyEngine.Webhooks
  alias LoyaltyEngine.Webhooks.Event
  alias LoyaltyEngineApi.JsonApi.Pagination

  @doc "A document with a page of events, its pagination links, and the total."
  @spec index(Webhooks.event_listing()) :: map()
  def index(%{entries: events, total: total, page: page}) do
    %{
      data: Enum.map(events, &resource/1),
      links: Pagination.links(~p"/api/v1/webhook-events", page, total),
      meta: Pagination.meta(total)
    }
  end

  @doc "A document with one event, without its payload and attempts."
  @spec summary(Event.t()) :: map()
  def summary(event), do: %{data: resource(event)}

  @doc "A document with one event, its payload, and its attempts in order."
  @spec show(Event.t()) :: map()
  def show(event) do
    details = %{
      payload: Jason.decode!(event.payload),
      attempts: Enum.map(event.attempts, &attempt/1)
    }

    %{data: update_in(resource(event).attributes, &Map.merge(&1, details))}
  end

  defp resource(event) do
    %{
      type: "webhookEvents",
      id: event.public_id,
      attributes: %{
        eventType: Atom.to_string(event.type),
        status: Atom.to_string(event.status),
        transactionId: event.transaction_id,
        importId: event.import_id,
        insertedAt: event.inserted_at,
        updatedAt: event.updated_at
      }
    }
  end

  defp attempt(attempt) do
    %{
      number: attempt.number,
      url: attempt.url,
      statusCode: attempt.status_code,
      error: attempt.error,
      durationMs: attempt.duration_ms,
      attemptedAt: attempt.inserted_at
    }
  end
end
