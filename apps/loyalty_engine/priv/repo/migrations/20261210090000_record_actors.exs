defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.RecordActors do
  use Ecto.Migration

  # Who acted (D52): the user or the API key that recorded a transaction, and
  # the users who created and revoked an API key. Earlier rows have none.
  def change do
    alter table(:transactions) do
      add :acted_by_user_id,
          references(:users, column: :public_id, type: :uuid, on_delete: :restrict)

      add :acted_by_api_key_id,
          references(:api_keys, column: :public_id, type: :uuid, on_delete: :restrict)
    end

    create constraint(:transactions, :transactions_one_actor,
             check: "num_nonnulls(acted_by_user_id, acted_by_api_key_id) <= 1"
           )

    alter table(:api_keys) do
      add :created_by_user_id,
          references(:users, column: :public_id, type: :uuid, on_delete: :restrict)

      add :revoked_by_user_id,
          references(:users, column: :public_id, type: :uuid, on_delete: :restrict)
    end
  end
end
