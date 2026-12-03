defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CreateAccounts do
  use Ecto.Migration

  def change do
    create table(:accounts) do
      add :public_id, :uuid, null: false
      add :program_id, references(:programs, on_delete: :restrict), null: false
      add :kind, :text, null: false
      # Only a member account has a wallet and a projected balance (D24, D27).
      add :wallet_id, references(:wallets, on_delete: :restrict)
      add :balance, :bigint

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:accounts, [:public_id])

    create unique_index(:accounts, [:wallet_id, :program_id],
             where: "wallet_id IS NOT NULL",
             name: :accounts_member_program_index
           )

    create unique_index(:accounts, [:program_id, :kind],
             where: "wallet_id IS NULL",
             name: :accounts_system_kind_index
           )

    create constraint(:accounts, :accounts_kind,
             check: "kind IN ('member', 'issuance', 'redemption', 'expiration')"
           )

    create constraint(:accounts, :accounts_member_wallet,
             check: "(kind = 'member') = (wallet_id IS NOT NULL)"
           )

    create constraint(:accounts, :accounts_member_balance,
             check: "(kind = 'member') = (balance IS NOT NULL)"
           )

    create constraint(:accounts, :accounts_balance_not_negative, check: "balance >= 0")
  end
end
