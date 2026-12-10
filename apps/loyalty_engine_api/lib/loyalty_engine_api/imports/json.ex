defmodule LoyaltyEngineApi.Imports.JSON do
  @moduledoc """
  Renders a partner's imports as JSON:API `imports` resources, and their rows
  as `importRows` (D68). A row's fields but its customer reference are its
  `data`, named as in the file.
  """

  use LoyaltyEngineApi, :verified_routes

  alias LoyaltyEngine.Imports
  alias LoyaltyEngine.Imports.Import
  alias LoyaltyEngineApi.JsonApi.Pagination

  @doc "A document with a page of imports, its pagination links, and the total."
  @spec index(Imports.listing()) :: map()
  def index(%{entries: imports, total: total, page: page}) do
    %{
      data: Enum.map(imports, &resource/1),
      links: Pagination.links(~p"/api/v1/imports", page, total),
      meta: Pagination.meta(total)
    }
  end

  @doc "A document with one import."
  @spec show(Import.t()) :: map()
  def show(import), do: %{data: resource(import)}

  @doc "A document with a page of an import's rows, whose links keep the filter."
  @spec rows(Imports.row_listing(), %{atom() => String.t()}) :: map()
  def rows(%{entries: rows, total: total, page: page, import: import}, filter) do
    path = ~p"/api/v1/imports/#{import.public_id}/rows"

    %{
      data: Enum.map(rows, &row(&1, import)),
      links: Pagination.links(path, page, total, filter),
      meta: Pagination.meta(total)
    }
  end

  defp resource(import) do
    %{
      type: "imports",
      id: import.public_id,
      attributes: %{
        status: Atom.to_string(import.status),
        totalRows: import.total_rows,
        pendingRows: import.total_rows - import.applied_rows - import.failed_rows,
        appliedRows: import.applied_rows,
        failedRows: import.failed_rows,
        insertedAt: import.inserted_at
      }
    }
  end

  # A row has no public id of its own: its import and its line identify it.
  defp row(row, import) do
    %{
      type: "importRows",
      id: "#{import.public_id}:#{row.line}",
      attributes: %{
        line: row.line,
        record: Atom.to_string(row.record),
        customerReference: row.customer_reference,
        data: data(row),
        status: Atom.to_string(row.status),
        reason: row.reason,
        transactionId: row.transaction_id
      }
    }
  end

  defp data(%{record: :customer, data: data}), do: Map.take(data, ["name", "email"])

  defp data(%{record: :operation, data: data}) do
    %{
      operationId: data["operation_id"],
      type: data["type"],
      currency: data["currency"],
      amount: data["amount"],
      externalReference: data["external_reference"]
    }
  end
end
