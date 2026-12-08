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
  alias LoyaltyEngine.Webhooks.Signature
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

  @doc """
  The partner's endpoint; its secret is not to be shown. A partner without
  one gets one at the demo receiver, enabled, the first time.
  """
  @spec fetch_endpoint(term()) :: {:ok, Endpoint.t()} | {:error, :partner_not_found}
  defdelegate fetch_endpoint(partner_id), to: ManageEndpoint, as: :fetch

  @doc """
  Creates the partner's endpoint, an `https` URL, enabled unless `enabled`
  says otherwise, with a new secret to show once; or updates its URL and
  whether it is enabled, keeping its secret. `demo_receiver: true` sets the
  demo receiver's URL instead of `url`. Returns `{:error,
  :partner_not_found}` for a partner id that is not a UUID, and the changeset
  for an invalid URL or an unknown partner.
  """
  @spec put_endpoint(term(), ManageEndpoint.attrs()) ::
          {:ok, Endpoint.t(), EndpointRegistrar.outcome()}
          | {:error, :partner_not_found | Ecto.Changeset.t()}
  defdelegate put_endpoint(partner_id, attrs), to: ManageEndpoint, as: :put

  @doc "Gives the partner's endpoint a new secret, to show once."
  @spec rotate_secret(term()) :: {:ok, Endpoint.t()} | {:error, :partner_not_found}
  defdelegate rotate_secret(partner_id), to: ManageEndpoint

  @doc "The URL of the demo receiver for the partner, its default endpoint (step 8.5)."
  @spec demo_receiver_url(Ecto.UUID.t()) :: String.t()
  defdelegate demo_receiver_url(partner_id), to: ManageEndpoint

  @doc "Whether the endpoint is the demo receiver."
  @spec demo_receiver?(Endpoint.t()) :: boolean()
  defdelegate demo_receiver?(endpoint), to: ManageEndpoint

  @doc """
  Verifies a delivery as its partner does, with the endpoint's secret: the
  `webhook-*` headers, among any `{name, value}` pairs, and the body, at
  `now` in Unix seconds.
  """
  @spec verify_delivery(String.t(), [{String.t(), String.t()}], binary(), integer()) ::
          :ok | {:error, Signature.verify_error()}
  defdelegate verify_delivery(secret, headers, body, now), to: Signature, as: :verify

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
