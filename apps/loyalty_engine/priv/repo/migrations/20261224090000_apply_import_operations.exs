defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.ApplyImportOperations do
  @moduledoc """
  Keeps the transaction of each applied operation of an import, and finds the
  imports with pending customers, whose operations wait (D68). It also
  completes the imports whose rows had all settled before, when nothing did.
  """

  use Ecto.Migration

  def change do
    alter table(:import_rows) do
      add :transaction_id,
          references(:transactions, column: :public_id, type: :uuid, on_delete: :restrict)
    end

    create constraint(:import_rows, :import_rows_transaction_when_applied,
             check: "(record = 'operation' AND status = 'applied') = (transaction_id IS NOT NULL)"
           )

    create index(:import_rows, [:import_id],
             name: :import_rows_pending_customers_index,
             where: "status = 'pending' AND record = 'customer'"
           )

    execute """
            UPDATE imports SET status = 'completed', updated_at = now()
            WHERE status = 'processing' AND NOT EXISTS (
              SELECT FROM import_rows
              WHERE import_rows.import_id = imports.id AND import_rows.status = 'pending'
            )
            """,
            ""
  end
end
