defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CreateUsers do
  use Ecto.Migration

  def change do
    create table(:users) do
      add :public_id, :uuid, null: false
      add :email, :text, null: false
      add :operator, :boolean, null: false, default: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:users, [:public_id])
    create unique_index(:users, ["lower(email)"], name: :users_lower_email_index)

    # Only hashes of the tokens are stored (D42).
    create table(:users_tokens) do
      add :public_id, :uuid, null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :context, :text, null: false
      add :token_hash, :binary, null: false
      add :name, :text

      timestamps(type: :utc_datetime_usec, updated_at: false)
    end

    create unique_index(:users_tokens, [:public_id])
    create unique_index(:users_tokens, [:context, :token_hash])
    create index(:users_tokens, [:user_id])

    create constraint(:users_tokens, :users_tokens_context,
             check: "context IN ('sign_in_link', 'session', 'personal')"
           )

    create constraint(:users_tokens, :users_tokens_personal_name,
             check: "(context = 'personal') = (name IS NOT NULL)"
           )
  end
end
