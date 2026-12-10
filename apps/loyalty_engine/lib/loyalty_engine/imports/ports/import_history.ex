defmodule LoyaltyEngine.Imports.Ports.ImportHistory do
  @moduledoc "Outbound port of `ReviewImports` (D68): it reads a partner's imports and their rows."

  alias LoyaltyEngine.Imports.Import
  alias LoyaltyEngine.Imports.Row
  alias LoyaltyEngine.Infrastructure.Page

  @typedoc "A module that implements this port."
  @type t :: module()

  @typedoc "Which rows to list: all, or those of a status."
  @type row_filter :: %{optional(:status) => Row.status()}

  @doc "A page of the partner's imports with their progress, newest first, and their total."
  @callback list_imports(Ecto.UUID.t(), Page.t()) :: Page.result(Import.t())

  @doc "The partner's import of a public id, with its progress."
  @callback fetch_import(Ecto.UUID.t(), Ecto.UUID.t()) ::
              {:ok, Import.t()} | {:error, :not_found}

  @doc """
  A page of an import's rows that match the filter, by line, and their total, as
  of when the import was read.
  """
  @callback list_rows(Import.t(), row_filter(), Page.t()) :: Page.result(Row.t())
end
