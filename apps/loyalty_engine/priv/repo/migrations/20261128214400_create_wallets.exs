defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CreateWallets do
  use Ecto.Migration

  def change do
    create table(:wallets) do
      add :public_id, :uuid, null: false
      # The member is referred to by its public id, the identity other contexts
      # use, so no internal id crosses the Accounts and Loyalty contexts (D19).
      add :member_id,
          references(:members, column: :public_id, type: :uuid, on_delete: :restrict),
          null: false

      timestamps(type: :utc_datetime_usec, updated_at: false)
    end

    create unique_index(:wallets, [:public_id])
    create unique_index(:wallets, [:member_id])
  end
end
