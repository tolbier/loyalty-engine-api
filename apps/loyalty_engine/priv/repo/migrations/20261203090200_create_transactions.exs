defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CreateTransactions do
  use Ecto.Migration

  def change do
    create table(:transactions) do
      add :public_id, :uuid, null: false
      add :type, :text, null: false
      add :external_reference, :text
      # The client's key and the SHA-256 of its request, kept forever (D28).
      add :idempotency_key, :text, null: false
      add :request_fingerprint, :binary, null: false
      add :reverses_id, references(:transactions, on_delete: :restrict)

      timestamps(type: :utc_datetime_usec, updated_at: false)
    end

    create unique_index(:transactions, [:public_id])
    create unique_index(:transactions, [:idempotency_key])
    # A transaction is reversed at most once.
    create unique_index(:transactions, [:reverses_id])

    create constraint(:transactions, :transactions_type,
             check: "type IN ('earn', 'redeem', 'reversal')"
           )

    create constraint(:transactions, :transactions_reversal,
             check: "(type = 'reversal') = (reverses_id IS NOT NULL)"
           )

    create constraint(:transactions, :transactions_idempotency_key_format,
             check: "idempotency_key ~ '^[\\x20-\\x7E]{1,255}$'"
           )

    create constraint(:transactions, :transactions_request_fingerprint_length,
             check: "octet_length(request_fingerprint) = 32"
           )

    create constraint(:transactions, :transactions_external_reference_length,
             check: "char_length(external_reference) BETWEEN 1 AND 255"
           )
  end
end
