defmodule LoyaltyEngine.Audit.Adapters.Ecto.EntryStore do
  @moduledoc """
  Ecto store of the audit log (D57), which implements the `EntryRecorder` and
  `EntryCatalog` ports. It only inserts: a trigger rejects any update or
  delete, and the unique index on the action, subject, and partner makes a
  retried request record nothing new.
  """

  @behaviour LoyaltyEngine.Audit.Ports.EntryCatalog
  @behaviour LoyaltyEngine.Audit.Ports.EntryRecorder

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Audit.Entry
  alias LoyaltyEngine.Audit.Ports.EntryCatalog
  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Infrastructure.Repo

  @impl true
  @spec insert_entry(Entry.t()) :: :ok
  def insert_entry(%Entry{} = entry) do
    {:ok, _entry} =
      Repo.insert(entry,
        on_conflict: :nothing,
        conflict_target: {:unsafe_fragment, "(action, subject_id, partner_id)"}
      )

    :ok
  end

  @impl true
  @spec list_entries(Page.t(), EntryCatalog.filter()) :: Page.result(Entry.t())
  def list_entries(page, filter) do
    query = filtered(filter)

    entries =
      Repo.all(
        from e in query, order_by: [desc: e.id], limit: ^page.size, offset: ^Page.offset(page)
      )

    %{entries: entries, total: Repo.aggregate(query, :count)}
  end

  defp filtered(%{partner_id: partner_id}),
    do: from(e in Entry, where: e.partner_id == ^partner_id)

  defp filtered(_filter), do: Entry
end
