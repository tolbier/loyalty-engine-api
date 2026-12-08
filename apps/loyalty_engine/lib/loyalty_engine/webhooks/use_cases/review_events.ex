defmodule LoyaltyEngine.Webhooks.UseCases.ReviewEvents do
  @moduledoc """
  Use case that lists a partner's events, shows one with its attempts, and
  redelivers a failed one with a new job for the same event and id (D62).
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Webhooks.Event
  alias LoyaltyEngine.Webhooks.Ports.EventHistory

  @typedoc "The events of a page, their total number, and the page."
  @type listing :: %{entries: [Event.t()], total: non_neg_integer(), page: Page.t()}

  @doc "Validates the page with `Page.new/1` and lists the partner's events, newest first."
  @spec list(Ecto.UUID.t(), term()) :: {:ok, listing()} | {:error, :invalid_page}
  def list(partner_id, page_attrs) do
    with {:ok, page} <- Page.new(page_attrs) do
      {:ok, partner_id |> event_history().list_events(page) |> Map.put(:page, page)}
    end
  end

  @doc "The partner's event of a public id, with its attempts."
  @spec fetch(Ecto.UUID.t(), term()) :: {:ok, Event.t()} | {:error, :not_found}
  def fetch(partner_id, public_id) when is_binary(public_id),
    do: event_history().fetch_event(partner_id, public_id)

  def fetch(_partner_id, _public_id), do: {:error, :not_found}

  @doc "Redelivers the partner's failed event of a public id."
  @spec redeliver(Ecto.UUID.t(), term()) ::
          {:ok, Event.t()} | {:error, :not_found | :not_failed}
  def redeliver(partner_id, public_id) when is_binary(public_id),
    do: event_history().redeliver_event(partner_id, public_id)

  def redeliver(_partner_id, _public_id), do: {:error, :not_found}

  @spec event_history() :: EventHistory.t()
  defp event_history, do: Config.fetch!(LoyaltyEngine.Webhooks, :event_history)
end
