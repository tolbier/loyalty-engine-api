defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CreateApiKeys do
  use Ecto.Migration

  # A partner's API keys (D42, D47): the lookup id of `le_live_<id>_<secret>`
  # finds the key, and only the SHA-256 hash of the secret is stored.
  def change do
    create table(:api_keys) do
      add :public_id, :uuid, null: false

      add :partner_id,
          references(:partners, column: :public_id, type: :uuid, on_delete: :restrict),
          null: false

      add :lookup_id, :text, null: false
      add :secret_hash, :binary, null: false
      add :name, :text, null: false
      add :last_used_at, :utc_datetime_usec
      add :revoked_at, :utc_datetime_usec

      timestamps(type: :utc_datetime_usec, updated_at: false)
    end

    create unique_index(:api_keys, [:public_id])
    create unique_index(:api_keys, [:lookup_id])
    create index(:api_keys, [:partner_id])

    create constraint(:api_keys, :api_keys_name_length,
             check: "char_length(name) BETWEEN 1 AND 100"
           )
  end
end
