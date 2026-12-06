defmodule LoyaltyEngine.Audit.Ports.EntryRecorder do
  @moduledoc "Outbound port of `RecordAction`: it appends an entry to the audit log (D57)."

  alias LoyaltyEngine.Audit.Entry

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Appends an entry. An entry of the same action, subject, and partner is
  recorded once, so a retried request adds nothing.
  """
  @callback insert_entry(Entry.t()) :: :ok
end
