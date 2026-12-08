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
  alias LoyaltyEngine.Webhooks.UseCases.RecordMovement
  alias LoyaltyEngine.Webhooks.UseCases.SetEndpoint

  @doc """
  Records the event of a partner's movement, a transaction with its entries
  loaded, and enqueues its delivery, in the caller's database transaction. A
  partner without an enabled endpoint records nothing, and a movement already
  recorded, such as a retried request's, records nothing new.
  """
  @spec record_movement(Ecto.UUID.t(), Transaction.t()) :: :ok
  defdelegate record_movement(partner_id, transaction), to: RecordMovement, as: :call

  @doc """
  Sets the partner's endpoint, an `https` URL, with a new secret, which
  rotates it when one was set. The endpoint returned carries the secret, to
  show once. Returns `{:error, :partner_not_found}` for a partner id that is
  not a UUID, and the changeset for an invalid URL or an unknown partner.
  """
  @spec set_endpoint(term(), term()) ::
          {:ok, Endpoint.t()} | {:error, :partner_not_found | Ecto.Changeset.t()}
  defdelegate set_endpoint(partner_id, url), to: SetEndpoint, as: :call
end
