defmodule LoyaltyEngine.Imports.Ports.ImportRecorder do
  @moduledoc "Outbound port of `AcceptFile` (D68): it stores an import with its rows."

  alias LoyaltyEngine.Imports.Import
  alias LoyaltyEngine.Imports.ImportFile

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Stores an import and its rows, pending, together or not at all."
  @callback insert_import(Import.t(), [ImportFile.row()]) :: {:ok, Import.t()}
end
