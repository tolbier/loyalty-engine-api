defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.IndexPendingImportRows do
  @moduledoc "Finds the pending rows of the imports, which the pipeline reads in order (D68)."

  use Ecto.Migration

  def change do
    create index(:import_rows, [:id],
             name: :import_rows_pending_index,
             where: "status = 'pending'"
           )
  end
end
