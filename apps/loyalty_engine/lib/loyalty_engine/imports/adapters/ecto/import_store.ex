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
         join: i in assoc(r, :import),
         where: r.status == :pending and r.record == :customer and r.id not in ^except,
         order_by: r.id,
         limit: ^limit,
         preload: [import: i]
     )}
  rescue
    error in [DBConnection.ConnectionError, Postgrex.Error] ->
      Logger.error("could not read the pending import rows: " <> Exception.message(error))
      {:error, :unavailable}
  end

  @impl true
  @spec settle([{Row.t(), Outcome.t()}]) :: :ok
  def settle(outcomes) do
    ids_by_outcome =
      Enum.group_by(outcomes, fn {_row, outcome} -> outcome end, fn {row, _outcome} -> row.id end)

    {:ok, :settled} =
      Repo.transact(fn ->
        Enum.each(ids_by_outcome, fn {outcome, ids} ->
          Repo.update_all(
            from(r in Row, where: r.id in ^ids and r.status == :pending),
            set: changes(outcome)
          )
        end)

        {:ok, :settled}
      end)

    :ok
  end

  defp changes(:applied), do: [status: :applied]
  defp changes({:failed, reason}), do: [status: :failed, reason: reason]
end
