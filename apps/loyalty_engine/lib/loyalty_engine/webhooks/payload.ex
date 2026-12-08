defmodule LoyaltyEngine.Webhooks.Payload do
  @moduledoc """
  The JSON body of a movement's event (D62): the event's id, type, and time,
  and the transaction as the API renders its attributes, with its member's
  public id and the customer reference the partner enrolled them under.
  """

  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "The member of the movement, as the partner knows them."
  @type member :: %{id: Ecto.UUID.t(), customer_reference: String.t() | nil}

  @doc "The JSON body of the event of a transaction, with its entries loaded."
  @spec build(String.t(), atom(), Transaction.t(), member() | nil) :: binary()
  def build(event_id, type, %Transaction{} = transaction, member) do
    Jason.encode!(%{
      id: event_id,
      type: type,
      timestamp: transaction.inserted_at,
      data: %{
        id: transaction.public_id,
        kind: transaction.type,
        reason: transaction.reason,
        externalReference: transaction.external_reference,
        insertedAt: transaction.inserted_at,
        reverses: reverses(transaction.reverses),
        member: member && %{id: member.id, customerReference: member.customer_reference},
        entries: Enum.map(transaction.entries, &entry/1)
      }
    })
  end

  defp reverses(%Transaction{public_id: id}), do: id
  defp reverses(_none), do: nil

  defp entry(entry) do
    %{
      account: entry.account.public_id,
      currency: entry.account.program.currency,
      amount: entry.amount
    }
  end
end
