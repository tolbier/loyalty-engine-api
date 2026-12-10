defmodule LoyaltyEngine.Webhooks.UseCases.RecordEvent do
  @moduledoc """
  Records an event of a partner and enqueues its delivery, in the caller's
  database transaction (D62). Every partner has an endpoint from its
  registration (step 8.7): only a disabled one records nothing, and a missing
  one raises, rolling back what the event notifies, rather than losing it.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Webhooks.Event
  alias LoyaltyEngine.Webhooks.Ports.EventRecorder
  alias LoyaltyEngine.Webhooks.UseCases.ManageEndpoint

  @doc "Records the event that `build` returns, called only if it is to be recorded."
  @spec call(Ecto.UUID.t(), (-> Event.t())) :: :ok
  def call(partner_id, build) do
    case ManageEndpoint.fetch(partner_id) do
      {:ok, %{enabled: true}} -> event_recorder().insert_event(build.())
      {:ok, %{enabled: false}} -> :ok
      {:error, :partner_not_found} -> raise "the partner #{partner_id} has no webhook endpoint"
    end
  end

  @spec event_recorder() :: EventRecorder.t()
  defp event_recorder, do: Config.fetch!(LoyaltyEngine.Webhooks, :event_recorder)
end
