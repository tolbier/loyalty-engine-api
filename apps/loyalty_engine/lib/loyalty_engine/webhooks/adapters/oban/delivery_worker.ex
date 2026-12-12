defmodule LoyaltyEngine.Webhooks.Adapters.Oban.DeliveryWorker do
  @moduledoc """
  Oban worker that delivers one webhook event, in the `webhooks` queue
  (D62). Oban runs it under its supervision and retries a failed attempt as
  `DeliveryPolicy` says, 8 attempts in all over about 28 hours; the last one
  marks the event `failed`.
  """

  alias LoyaltyEngine.Webhooks.DeliveryPolicy
  alias LoyaltyEngine.Webhooks.UseCases.DeliverEvent

  use Oban.Worker, queue: :webhooks, max_attempts: DeliveryPolicy.max_attempts()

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
  def backoff(%Oban.Job{attempt: attempt}), do: DeliveryPolicy.retry_delay_s(attempt)

  # Above the client's time limit, so the client's timeout is the one recorded.
  @impl Oban.Worker
  @spec timeout(Oban.Job.t()) :: pos_integer()
  def timeout(_job), do: DeliveryPolicy.response_timeout_ms() + 5_000
end
