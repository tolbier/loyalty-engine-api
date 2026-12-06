defmodule LoyaltyEngine.Audit.Ports.EntryCatalog do
  @moduledoc "Outbound port of `ListEntries`: it reads the audit log for the operator (D57)."

  alias LoyaltyEngine.Audit.Entry
  alias LoyaltyEngine.Infrastructure.Page

  @typedoc "A module that implements this port."
  @type t :: module()

  @typedoc "Which entries to list: all, or those of one partner."
  @type filter :: %{optional(:partner_id) => Ecto.UUID.t()}

  @doc "Returns a page of entries, newest first, and their total number."
  @callback list_entries(Page.t(), filter()) :: Page.result(Entry.t())
end
