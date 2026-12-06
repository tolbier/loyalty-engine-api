defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CreateAuditEntries do
  use Ecto.Migration

  # The audit log (D57): who did what, for which partner, and when. Its rows
  # are snapshots, so they keep no foreign keys, and a trigger keeps the table
  # append-only.
  def up do
    create table(:audit_entries) do
      add :public_id, :uuid, null: false
      add :action, :string, null: false
      add :actor_type, :string, null: false
      add :actor_id, :uuid, null: false
      add :actor_label, :string, null: false
      add :partner_id, :uuid
      add :subject_type, :string, null: false
      add :subject_id, :uuid, null: false

      timestamps(type: :utc_datetime_usec, updated_at: false)
    end

    create unique_index(:audit_entries, [:public_id])

    # A retried request records its action once.
    execute """
    CREATE UNIQUE INDEX audit_entries_once_index
    ON audit_entries (action, subject_id, partner_id) NULLS NOT DISTINCT
    """

    create index(:audit_entries, [:partner_id, :id])

    execute """
    CREATE FUNCTION audit_entries_append_only() RETURNS trigger AS $$
    BEGIN
      RAISE EXCEPTION 'audit_entries is append-only';
    END;
    $$ LANGUAGE plpgsql
    """

    execute """
    CREATE TRIGGER audit_entries_append_only
    BEFORE UPDATE OR DELETE OR TRUNCATE ON audit_entries
    FOR EACH STATEMENT EXECUTE FUNCTION audit_entries_append_only()
    """
  end

  def down do
    execute "DROP TRIGGER audit_entries_append_only ON audit_entries"
    execute "DROP FUNCTION audit_entries_append_only()"
    drop table(:audit_entries)
  end
end
