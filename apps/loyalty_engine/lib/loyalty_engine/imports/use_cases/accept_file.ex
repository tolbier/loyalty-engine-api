defmodule LoyaltyEngine.Imports.UseCases.AcceptFile do
  @moduledoc """
  Use case that accepts a partner's file as an import, with a pending row per
  line (D68). A file that is rejected stores nothing.
  """

  alias LoyaltyEngine.Imports.Import
  alias LoyaltyEngine.Imports.ImportFile
  alias LoyaltyEngine.Imports.Ports.ImportRecorder
  alias LoyaltyEngine.Infrastructure.Config

  @doc "Stores the import through the `import_recorder` configured for `LoyaltyEngine.Imports`."
  @spec call(Ecto.UUID.t(), binary(), Import.actor()) ::
          {:ok, Import.t()} | {:error, ImportFile.error()}
  def call(partner_id, content, actor) do
    with {:ok, rows} <- ImportFile.parse(content) do
      partner_id
      |> Import.new(actor, length(rows))
      |> import_recorder().insert_import(rows)
    end
  end

  @spec import_recorder() :: ImportRecorder.t()
  defp import_recorder, do: Config.fetch!(LoyaltyEngine.Imports, :import_recorder)
end
