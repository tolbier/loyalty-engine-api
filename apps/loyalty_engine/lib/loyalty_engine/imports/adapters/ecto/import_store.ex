defmodule LoyaltyEngine.Imports.Adapters.Ecto.ImportStore do
  @moduledoc "Ecto adapter that stores the imports and their rows (D68)."

  @behaviour LoyaltyEngine.Imports.Ports.ImportRecorder

  alias LoyaltyEngine.Imports.Import
  alias LoyaltyEngine.Imports.ImportFile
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
end
