defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CreateImports do
  @moduledoc """
  Adds the imports of the partners' files and their rows (D68). An import has
  the actor that uploaded it, and a row has a reason only when it failed.
  """

  use Ecto.Migration

  def change do
    create table(:imports) do
      add :public_id, :uuid, null: false

      add :partner_id,
          references(:partners, column: :public_id, type: :uuid, on_delete: :restrict),
          null: false

      add :status, :text, null: false, default: "processing"
      add :total_rows, :integer, null: false

      add :acted_by_user_id,
          references(:users, column: :public_id, type: :uuid, on_delete: :restrict)

      add :acted_by_api_key_id,
          references(:api_keys, column: :public_id, type: :uuid, on_delete: :restrict)

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:imports, [:public_id])
    create index(:imports, [:partner_id, :id])

    create constraint(:imports, :imports_status, check: "status IN ('processing', 'completed')")
    create constraint(:imports, :imports_total_rows_positive, check: "total_rows > 0")

    create constraint(:imports, :imports_one_actor,
             check: "num_nonnulls(acted_by_user_id, acted_by_api_key_id) = 1"
           )

    create table(:import_rows) do
      add :import_id, references(:imports, on_delete: :restrict), null: false
      add :line, :integer, null: false
      add :record, :text, null: false
      add :customer_reference, :text, null: false
      add :data, :map, null: false
      add :status, :text, null: false, default: "pending"
      add :reason, :text
    end

    create unique_index(:import_rows, [:import_id, :line])

    create constraint(:import_rows, :import_rows_record,
             check: "record IN ('customer', 'operation')"
           )

    create constraint(:import_rows, :import_rows_status,
             check: "status IN ('pending', 'applied', 'failed')"
           )

    create constraint(:import_rows, :import_rows_reason_when_failed,
             check: "(status = 'failed') = (reason IS NOT NULL)"
           )
  end
end
