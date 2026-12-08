defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CreateWebhooks do
  use Ecto.Migration

  # The partners' webhook endpoints, the events of their movements, and every
  # delivery attempt (D62).
  def change do
    create table(:webhook_endpoints) do
      add :partner_id,
          references(:partners, column: :public_id, type: :uuid, on_delete: :restrict),
          null: false

      add :url, :text, null: false
      # Encrypted with AES-256-GCM: the API signs with it, so it cannot be a hash.
      add :secret, :binary, null: false
      add :enabled, :boolean, null: false, default: true

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:webhook_endpoints, [:partner_id])

    create constraint(:webhook_endpoints, :url_is_https, check: "url LIKE 'https://%'")

    create table(:webhook_events) do
      add :public_id, :text, null: false

      add :partner_id,
          references(:partners, column: :public_id, type: :uuid, on_delete: :restrict),
          null: false

      add :transaction_id,
          references(:transactions, column: :public_id, type: :uuid, on_delete: :restrict),
          null: false

      add :type, :text, null: false
      # The JSON body, built once, so every attempt sends the same bytes.
      add :payload, :binary, null: false
      add :status, :text, null: false, default: "pending"

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:webhook_events, [:public_id])
    # One event per movement: a retried request records nothing new.
    create unique_index(:webhook_events, [:transaction_id])
    create index(:webhook_events, [:partner_id, :id])

    create constraint(:webhook_events, :type_is_known,
             check:
               "type IN ('transaction.earned', 'transaction.redeemed', 'transaction.reversed')"
           )

    create constraint(:webhook_events, :status_is_known,
             check: "status IN ('pending', 'delivered', 'failed')"
           )

    create table(:webhook_attempts) do
      add :event_id, references(:webhook_events, on_delete: :restrict), null: false
      add :number, :integer, null: false
      add :url, :text, null: false
      add :status_code, :integer
      add :error, :text
      add :duration_ms, :integer, null: false

      timestamps(type: :utc_datetime_usec, updated_at: false)
    end

    create unique_index(:webhook_attempts, [:event_id, :number])

    create constraint(:webhook_attempts, :has_status_or_error,
             check: "(status_code IS NULL) <> (error IS NULL)"
           )

    # Append-only, as the audit log (D57): attempts are never changed.
    execute(
      """
      CREATE FUNCTION reject_webhook_attempt_change() RETURNS trigger AS $$
      BEGIN
        RAISE EXCEPTION 'webhook attempts are append-only';
      END;
      $$ LANGUAGE plpgsql
      """,
      "DROP FUNCTION reject_webhook_attempt_change()"
    )

    execute(
      """
      CREATE TRIGGER webhook_attempts_append_only
      BEFORE UPDATE OR DELETE OR TRUNCATE ON webhook_attempts
      FOR EACH STATEMENT EXECUTE FUNCTION reject_webhook_attempt_change()
      """,
      "DROP TRIGGER webhook_attempts_append_only ON webhook_attempts"
    )
  end
end
