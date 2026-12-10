defmodule LoyaltyEngine.Webhooks.UseCases.RecordImport do
  @moduledoc """
  Use case that records the event of a partner's completed import (D68), with
  its totals, and enqueues its delivery.
  """

  alias LoyaltyEngine.Imports.Import
  alias LoyaltyEngine.Webhooks.Event
  alias LoyaltyEngine.Webhooks.Payload
  alias LoyaltyEngine.Webhooks.UseCases.RecordEvent

  @doc "Records the event of the import, with its progress, for its partner."
  @spec call(Import.t()) :: :ok
  def call(%Import{partner_id: partner_id} = import),
    do: RecordEvent.call(partner_id, fn -> event(import) end)

  defp event(import) do
    public_id = Event.generate_public_id()

    %Event{
      public_id: public_id,
      partner_id: import.partner_id,
      import_id: import.public_id,
      type: :"import.completed",
      payload: Payload.import_completed(public_id, import)
    }
  end
end
