defmodule LoyaltyEngine.Webhooks.Adapters.Ecto.EventStore do
  @moduledoc """
  Ecto adapter of the webhook events and their attempts (D62). It records an
  event with its Oban job in one transaction, which joins the movement's, so
  the jobs table is the outbox. An attempt locks its event, so two jobs of
  one event number their attempts one after the other, and a `delivered`
  event stays delivered whichever ends first. It also lists a
  partner's events and redelivers a failed one.
  """

  @behaviour LoyaltyEngine.Webhooks.Ports.DeliveryLog
  @behaviour LoyaltyEngine.Webhooks.Ports.EventHistory
  @behaviour LoyaltyEngine.Webhooks.Ports.EventRecorder

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Infrastructure.Transaction
  alias LoyaltyEngine.Webhooks.Adapters.Oban.DeliveryWorker
  alias LoyaltyEngine.Webhooks.Attempt
  alias LoyaltyEngine.Webhooks.Endpoint
  alias LoyaltyEngine.Webhooks.Event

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
        # The status is read under the lock that numbers the attempts, so an
        # attempt that overlapped one that delivered the event never demotes
        # it, whichever ends first.
        current =
          Repo.one!(
            from e in Event, where: e.id == ^event_id, lock: "FOR UPDATE", select: e.status
          )

        number =
          Repo.one(from a in Attempt, where: a.event_id == ^event_id, select: max(a.number)) || 0

        Repo.insert!(%{attempt | event_id: event_id, number: number + 1})

        Repo.update_all(from(e in Event, where: e.id == ^event_id),
          set: [status: kept_status(current, status), updated_at: DateTime.utc_now()]
        )

        {:ok, :ok}
      end)

    :ok
  end

  defp kept_status(:delivered, _status), do: :delivered
  defp kept_status(_current, status), do: status

  @impl true
  @spec list_events(Ecto.UUID.t(), Page.t()) :: Page.result(Event.t())
  def list_events(partner_id, page) do
    query = of_partner(partner_id)

    # The id breaks ties between events of the same instant, so pages are stable.
    entries =
      Repo.all(
        from e in query,
          order_by: [desc: e.inserted_at, desc: e.id],
          limit: ^page.size,
          offset: ^Page.offset(page)
      )

    %{entries: entries, total: Repo.aggregate(query, :count)}
  end

  @impl true
  @spec fetch_event(Ecto.UUID.t(), String.t()) :: {:ok, Event.t()} | {:error, :not_found}
  def fetch_event(partner_id, public_id) do
    attempts = from a in Attempt, order_by: a.number

    query =
      from e in of_partner(partner_id),
        where: e.public_id == ^public_id,
        preload: [attempts: ^attempts]

    case Repo.one(query) do
      nil -> {:error, :not_found}
      event -> {:ok, event}
    end
  end

  @impl true
  @spec redeliver_event(Ecto.UUID.t(), String.t()) ::
          {:ok, Event.t()} | {:error, :not_found | :not_failed}
  def redeliver_event(partner_id, public_id) do
    Transaction.run(fn ->
      query =
        from e in of_partner(partner_id), where: e.public_id == ^public_id, lock: "FOR UPDATE"

      case Repo.one(query) do
        %Event{status: :failed} = event ->
          event = Repo.update!(Ecto.Changeset.change(event, status: :pending))
          :ok = enqueue(event.id)
          {:ok, event}

        %Event{} ->
          {:error, :not_failed}

        nil ->
          {:error, :not_found}
      end
    end)
  end

  defp of_partner(partner_id), do: from(e in Event, where: e.partner_id == ^partner_id)
end
