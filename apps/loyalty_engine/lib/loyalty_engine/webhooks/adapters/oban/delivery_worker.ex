defmodule LoyaltyEngine.Webhooks.Adapters.Oban.DeliveryWorker do
  @moduledoc """
  Oban worker that delivers one webhook event, in the `webhooks` queue
  (D62). Oban runs it under its supervision and retries a failed attempt,
  8 attempts in all over about 28 hours; the last one marks the event
  `failed`.
  """

  use Oban.Worker, queue: :webhooks, max_attempts: 8

  alias LoyaltyEngine.Webhooks.UseCases.DeliverEvent

  # Seconds to wait after each failed attempt: 5 s, 5 min, 30 min, 2 h, 5 h, 10 h, 10 h.
  @backoff_s [5, 300, 1_800, 7_200, 18_000, 36_000, 36_000]

  @impl Oban.Worker
  @spec perform(Oban.Job.t()) :: :ok | {:error, DeliverEvent.error()} | {:cancel, :not_found}
  def perform(%Oban.Job{args: %{"event_id" => event_id}} = job) do
    case DeliverEvent.call(event_id, job.attempt >= job.max_attempts) do
      {:error, :not_found} -> {:cancel, :not_found}
      result -> result
    end
  end

  @impl Oban.Worker
  @spec backoff(Oban.Job.t()) :: pos_integer()
  def backoff(%Oban.Job{attempt: attempt}), do: Enum.at(@backoff_s, attempt - 1, 36_000)

  # Above the client's 10 seconds, so the client's timeout is the one recorded.
  @impl Oban.Worker
  @spec timeout(Oban.Job.t()) :: pos_integer()
  def timeout(_job), do: 15_000
end
