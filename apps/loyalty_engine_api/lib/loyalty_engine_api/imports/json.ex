defmodule LoyaltyEngineApi.Imports.JSON do
  @moduledoc "Renders a partner's imports as JSON:API `imports` resources (D68)."

  alias LoyaltyEngine.Imports.Import

  @doc "A document with one import."
  @spec show(Import.t()) :: map()
  def show(import) do
    %{
      data: %{
        type: "imports",
        id: import.public_id,
        attributes: %{
          status: Atom.to_string(import.status),
          totalRows: import.total_rows,
          insertedAt: import.inserted_at
        }
      }
    }
  end
end
