defmodule LoyaltyEngine.Webhooks.Payload do
  @moduledoc """
  The JSON body of an event (D62): its id, type, and time, and what it
  notifies. A movement's is the transaction as the API renders its
  attributes, with its member's public id and the customer reference the
  partner enrolled them under, and a completed import's its totals (D68).
  """

  alias LoyaltyEngine.Imports.Import
  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "The member of the movement, as the partner knows them."
  @type member :: %{id: Ecto.UUID.t(), customer_reference: String.t() | nil}

  @doc "The JSON body of the event of a transaction, with its entries loaded."
  @spec movement(String.t(), atom(), Transaction.t(), member() | nil) :: binary()
  def movement(event_id, type, %Transaction{} = transaction, member) do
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

  @doc "The JSON body of the event of a completed import, with its progress."
  @spec import_completed(String.t(), Import.t()) :: binary()
  def import_completed(event_id, %Import{} = import) do
    Jason.encode!(%{
      id: event_id,
      type: :"import.completed",
      # Completing the import was its last update.
      timestamp: import.updated_at,
      data: %{
        id: import.public_id,
        totalRows: import.total_rows,
        appliedRows: import.applied_rows,
        failedRows: import.failed_rows,
        insertedAt: import.inserted_at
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
