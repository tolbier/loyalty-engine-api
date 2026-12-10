defmodule LoyaltyEngine.Imports.Adapters.Ecto.ImportStore do
  @moduledoc """
  Ecto adapter that stores the imports and their rows (D68), which implements
  the `ImportRecorder` and `RowQueue` ports.
  """

  @behaviour LoyaltyEngine.Imports.Ports.ImportRecorder
  @behaviour LoyaltyEngine.Imports.Ports.RowQueue

  require Logger

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Imports.Import
  alias LoyaltyEngine.Imports.ImportFile
  alias LoyaltyEngine.Imports.Outcome
  alias LoyaltyEngine.Imports.Row
  alias LoyaltyEngine.Infrastructure.Repo

  # PostgreSQL takes at most 65,535 parameters in a statement, and a row has 5.
  @rows_per_insert 5_000

  @impl true
  @spec insert_import(Import.t(), [ImportFile.row()]) :: {:ok, Import.t()}
  def insert_import(%Import{} = import, rows) do
    Repo.transact(fn ->
      stored = Repo.insert!(import)

      rows
      |> Stream.map(&Map.put(&1, :import_id, stored.id))
      |> Stream.chunk_every(@rows_per_insert)
      |> Enum.each(&Repo.insert_all(Row, &1))

      {:ok, stored}
    end)
  end

  @impl true
  @spec list_pending(pos_integer(), [pos_integer()]) ::
          {:ok, [Row.t()]} | {:error, :unavailable}
  def list_pending(limit, except) do
    {:ok,
     Repo.all(
       from r in Row,
         as: :row,
         join: i in assoc(r, :import),
         where: r.status == :pending and r.id not in ^except,
         where: r.record == :customer or not exists(pending_customers()),
         order_by: r.id,
         limit: ^limit,
         preload: [import: i]
     )}
  rescue
    error in [DBConnection.ConnectionError, Postgrex.Error] ->
      Logger.error("could not read the pending import rows: " <> Exception.message(error))
      {:error, :unavailable}
  end

  # The customers still pending of the import of a row.
  defp pending_customers do
    from c in Row,
      where:
        c.import_id == parent_as(:row).import_id and c.status == :pending and
          c.record == :customer,
      select: 1
  end

  @impl true
  @spec settle([{Row.t(), Outcome.t()}]) :: :ok
  def settle(outcomes) do
    {:ok, :settled} =
      Repo.transact(fn ->
        outcomes |> Enum.map(&values/1) |> settle_rows()
        outcomes |> Enum.map(fn {row, _outcome} -> row.import_id end) |> complete_imports()
        {:ok, :settled}
      end)

    :ok
  end

  defp values({%Row{id: id}, :applied}), do: values(id, "applied", nil, nil)

  defp values({%Row{id: id}, {:applied, transaction_id}}),
    do: values(id, "applied", nil, transaction_id)

  defp values({%Row{id: id}, {:failed, reason}}), do: values(id, "failed", reason, nil)

  defp values(id, status, reason, transaction_id),
    do: %{id: id, status: status, reason: reason, transaction_id: transaction_id}

  defp settle_rows(values) do
    types = %{id: :integer, status: :string, reason: :string, transaction_id: Ecto.UUID}

    Repo.update_all(
      from(r in Row,
        join: v in values(values, types),
        on: v.id == r.id,
        where: r.status == :pending,
        update: [set: [status: v.status, reason: v.reason, transaction_id: v.transaction_id]]
      ),
      []
    )
  end

  # The imports are locked first, so of two processes that settle the last
  # rows of one, the second sees the rows of the first.
  defp complete_imports(ids) do
    Repo.all(
      from i in Import, where: i.id in ^ids, order_by: i.id, select: i.id, lock: "FOR UPDATE"
    )

    Repo.update_all(
      from(i in Import,
        as: :import,
        where: i.id in ^ids and i.status == :processing and not exists(pending_rows())
      ),
      set: [status: :completed, updated_at: DateTime.utc_now()]
    )
  end

  defp pending_rows do
    from r in Row,
      where: r.import_id == parent_as(:import).id and r.status == :pending,
      select: 1
  end
end
