defmodule LoyaltyEngine.Imports.UseCases.ReviewImports do
  @moduledoc """
  Use case that lists a partner's imports, shows the progress of one, and
  lists what each of its rows did (D68).
  """

  alias LoyaltyEngine.Imports.Import
  alias LoyaltyEngine.Imports.Ports.ImportHistory
  alias LoyaltyEngine.Imports.Row
  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Infrastructure.PublicId

  @typedoc "The imports of a page, their total number, and the page."
  @type listing :: %{entries: [Import.t()], total: non_neg_integer(), page: Page.t()}

  @typedoc "The rows of a page, their total number, the page, and their import."
  @type row_listing :: %{
          entries: [Row.t()],
          total: non_neg_integer(),
          page: Page.t(),
          import: Import.t()
        }

  @doc "Validates the page with `Page.new/1` and lists the partner's imports, newest first."
  @spec list(Ecto.UUID.t(), term()) :: {:ok, listing()} | {:error, :invalid_page}
  def list(partner_id, page_attrs) do
    with {:ok, page} <- Page.new(page_attrs) do
      {:ok, partner_id |> import_history().list_imports(page) |> Map.put(:page, page)}
    end
  end

  @doc "The partner's import of a public id."
  @spec fetch(Ecto.UUID.t(), term()) :: {:ok, Import.t()} | {:error, :not_found}
  def fetch(partner_id, public_id) do
    with {:ok, uuid} <- PublicId.cast(public_id),
         do: import_history().fetch_import(partner_id, uuid)
  end

  @doc "Validates the page and lists the rows of the partner's import that match the filter."
  @spec list_rows(Ecto.UUID.t(), term(), ImportHistory.row_filter(), term()) ::
          {:ok, row_listing()} | {:error, :not_found | :invalid_page}
  def list_rows(partner_id, public_id, filter, page_attrs) do
    with {:ok, page} <- Page.new(page_attrs),
         {:ok, import} <- fetch(partner_id, public_id) do
      rows = import_history().list_rows(import, filter, page)
      {:ok, Map.merge(rows, %{page: page, import: import})}
    end
  end

  @spec import_history() :: ImportHistory.t()
  defp import_history, do: Config.fetch!(LoyaltyEngine.Imports, :import_history)
end
