defmodule LoyaltyEngine.Webhooks.UseCases.RecordMovement do
  @moduledoc """
  Use case that records the event of a partner's movement and enqueues its
  delivery, in the movement's database transaction (D62). A partner without
  an enabled endpoint records nothing.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.Transaction
  alias LoyaltyEngine.Members
  alias LoyaltyEngine.Webhooks.Event
  alias LoyaltyEngine.Webhooks.Payload
  alias LoyaltyEngine.Webhooks.Ports.EventRecorder

  @doc "Records the event of the transaction, with its entries loaded, for the partner."
  @spec call(Ecto.UUID.t(), Transaction.t()) :: :ok
  def call(partner_id, %Transaction{} = transaction) do
    if event_recorder().enabled_endpoint?(partner_id) do
      partner_id |> event(transaction) |> event_recorder().insert_event()
    else
      :ok
    end
  end

  defp event(partner_id, transaction) do
    public_id = Event.generate_public_id()
    type = Event.type_of(transaction.type)

    %Event{
      public_id: public_id,
      partner_id: partner_id,
      transaction_id: transaction.public_id,
      type: type,
      payload: Payload.build(public_id, type, transaction, member(partner_id, transaction))
    }
  end

  # The member whose account the movement touches, as the partner enrolled them.
  defp member(partner_id, transaction) do
    with [member_id | _rest] <- member_ids(transaction),
         [enrolment | _rest] <- Members.list_members_by_ids(partner_id, [member_id]) do
      %{id: member_id, customer_reference: enrolment.customer_reference}
    else
      [] -> nil
    end
  end

  defp member_ids(transaction),
    do: for(%{account: %{wallet: %{member_id: id}}} <- transaction.entries, uniq: true, do: id)

  @spec event_recorder() :: EventRecorder.t()
  defp event_recorder, do: Config.fetch!(LoyaltyEngine.Webhooks, :event_recorder)
end
