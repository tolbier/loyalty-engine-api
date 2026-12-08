defmodule LoyaltyEngine.Webhooks do
  @moduledoc """
  Public facade of the webhooks context (D62), which notifies each partner of
  its movements: every earn, redemption, and reversal records an event in the
  movement's transaction, and Oban delivers it, signed, to the partner's
  endpoint, retrying until it is delivered or its attempts run out.
  """

  use Boundary,
    deps: [LoyaltyEngine.Infrastructure, LoyaltyEngine.Ledger, LoyaltyEngine.Members],
    exports: [Endpoint, Event, Attempt, Signature]

  alias LoyaltyEngine.Ledger.Transaction
  alias LoyaltyEngine.Webhooks.Endpoint
  alias LoyaltyEngine.Webhooks.Event
  alias LoyaltyEngine.Webhooks.Ports.EndpointRegistrar
  alias LoyaltyEngine.Webhooks.UseCases.ManageEndpoint
  alias LoyaltyEngine.Webhooks.UseCases.RecordMovement
  alias LoyaltyEngine.Webhooks.UseCases.ReviewEvents

  @typedoc "The events of a page, their total number, and the page."
  @type event_listing :: ReviewEvents.listing()

  @doc """
  Records the event of a partner's movement, a transaction with its entries
  loaded, and enqueues its delivery, in the caller's database transaction. A
  partner without an enabled endpoint records nothing, and a movement already
  recorded, such as a retried request's, records nothing new.
  """
  @spec record_movement(Ecto.UUID.t(), Transaction.t()) :: :ok
  defdelegate record_movement(partner_id, transaction), to: RecordMovement, as: :call

  @doc "The partner's endpoint, or `{:error, :not_found}`; its secret is not to be shown."
  @spec fetch_endpoint(Ecto.UUID.t()) :: {:ok, Endpoint.t()} | {:error, :not_found}
  defdelegate fetch_endpoint(partner_id), to: ManageEndpoint, as: :fetch

  @doc """
  Creates the partner's endpoint, an `https` URL, enabled unless `enabled`
  says otherwise, with a new secret to show once; or updates its URL and
  whether it is enabled, keeping its secret. Returns `{:error,
  :partner_not_found}` for a partner id that is not a UUID, and the changeset
  for an invalid URL or an unknown partner.
  """
  @spec put_endpoint(term(), Endpoint.attrs()) ::
          {:ok, Endpoint.t(), EndpointRegistrar.outcome()}
          | {:error, :partner_not_found | Ecto.Changeset.t()}
  defdelegate put_endpoint(partner_id, attrs), to: ManageEndpoint, as: :put

  @doc "Gives the partner's endpoint a new secret, to show once, or `{:error, :not_found}`."
  @spec rotate_secret(Ecto.UUID.t()) :: {:ok, Endpoint.t()} | {:error, :not_found}
  defdelegate rotate_secret(partner_id), to: ManageEndpoint

  @doc "Lists a page of the partner's events, newest first, as `Page.new/1` validates it."
  @spec list_events(Ecto.UUID.t(), term()) :: {:ok, event_listing()} | {:error, :invalid_page}
  defdelegate list_events(partner_id, page), to: ReviewEvents, as: :list

  @doc "The partner's event of a public id, `evt_…`, with its attempts in order."
  @spec fetch_event(Ecto.UUID.t(), term()) :: {:ok, Event.t()} | {:error, :not_found}
  defdelegate fetch_event(partner_id, public_id), to: ReviewEvents, as: :fetch

  @doc """
  Redelivers the partner's failed event: sets it back to `pending` and
  enqueues a new job for the same event and id, whose attempts continue its
  numbering. Returns `{:error, :not_failed}` for an event that has not failed.
  """
  @spec redeliver_event(Ecto.UUID.t(), term()) ::
          {:ok, Event.t()} | {:error, :not_found | :not_failed}
  defdelegate redeliver_event(partner_id, public_id), to: ReviewEvents, as: :redeliver
end
