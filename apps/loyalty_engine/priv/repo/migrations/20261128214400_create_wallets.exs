defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CreateWallets do
  use Ecto.Migration

  def change do
    create table(:wallets) do
      add :public_id, :uuid, null: false
      add :member_id, references(:members, on_delete: :restrict), null: false

      timestamps(type: :utc_datetime_usec, updated_at: false)
    end

    create unique_index(:wallets, [:public_id])
    create unique_index(:wallets, [:member_id])
  end
end
