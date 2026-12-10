defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CountSettledImportRows do
  @moduledoc """
  Keeps how many rows of each import are applied and how many failed (D68), and
  counts those of the imports there already are.
  """

  use Ecto.Migration

  def change do
    alter table(:imports) do
      add :applied_rows, :integer, null: false, default: 0
      add :failed_rows, :integer, null: false, default: 0
    end

    execute """
            UPDATE imports SET applied_rows = counted.applied, failed_rows = counted.failed
            FROM (
              SELECT import_id,
                     count(*) FILTER (WHERE status = 'applied') AS applied,
                     count(*) FILTER (WHERE status = 'failed') AS failed
              FROM import_rows GROUP BY import_id
            ) AS counted
            WHERE counted.import_id = imports.id
            """,
            ""

    create constraint(:imports, :imports_settled_rows_within_total,
             check:
               "applied_rows >= 0 AND failed_rows >= 0 AND applied_rows + failed_rows <= total_rows"
           )
  end
end
