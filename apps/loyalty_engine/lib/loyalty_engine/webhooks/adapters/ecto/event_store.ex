defmodule LoyaltyEngine.Webhooks.Adapters.Ecto.EventStore do
  @moduledoc """
  Ecto adapter of the webhook events and their attempts (D62). It records an
  event with its Oban job in one transaction, which joins the movement's, so
  the jobs table is the outbox. An attempt locks its event, so two jobs of
  one event number their attempts one after the other.
  """

  @behaviour LoyaltyEngine.Webhooks.Ports.DeliveryLog
  @behaviour LoyaltyEngine.Webhooks.Ports.EventRecorder

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Infrastructure.Transaction
  alias LoyaltyEngine.Webhooks.Adapters.Oban.DeliveryWorker
  alias LoyaltyEngine.Webhooks.Attempt
  alias LoyaltyEngine.Webhooks.Endpoint
  alias LoyaltyEngine.Webhooks.Event

  @impl true
  @spec enabled_endpoint?(Ecto.UUID.t()) :: boolean()
  def enabled_endpoint?(partner_id),
    do: Repo.exists?(from e in Endpoint, where: e.partner_id == ^partner_id and e.enabled)

  @impl true
  @spec insert_event(Event.t()) :: :ok
  def insert_event(%Event{} = event) do
    {:ok, :ok} =
      Transaction.run(fn ->
        # A movement already notified keeps its event: nothing is inserted.
        case Repo.insert!(event, on_conflict: :nothing, conflict_target: :transaction_id) do
          %Event{id: nil} -> {:ok, :ok}
          %Event{id: id} -> {:ok, enqueue(id)}
        end
      end)

    :ok
  end

  defp enqueue(event_id) do
    Oban.insert!(DeliveryWorker.new(%{event_id: event_id}))
    :ok
  end

  @impl true
  @spec fetch_delivery(pos_integer()) :: {:ok, Event.t(), Endpoint.t()} | {:error, :not_found}
  def fetch_delivery(event_id) do
    query =
      from ev in Event,
        join: en in Endpoint,
        on: en.partner_id == ev.partner_id,
        where: ev.id == ^event_id,
        select: {ev, en}

    case Repo.one(query) do
      {event, endpoint} -> {:ok, event, endpoint}
      nil -> {:error, :not_found}
    end
  end

  @impl true
  @spec record_attempt(Event.t(), Attempt.t(), Event.status()) :: :ok
  def record_attempt(%Event{id: event_id}, %Attempt{} = attempt, status) do
    {:ok, :ok} =
      Transaction.run(fn ->
        Repo.one!(from e in Event, where: e.id == ^event_id, lock: "FOR UPDATE", select: e.id)

        number =
          Repo.one(from a in Attempt, where: a.event_id == ^event_id, select: max(a.number)) || 0

        Repo.insert!(%{attempt | event_id: event_id, number: number + 1})

        Repo.update_all(from(e in Event, where: e.id == ^event_id),
          set: [status: status, updated_at: DateTime.utc_now()]
        )

        {:ok, :ok}
      end)

    :ok
  end
end
