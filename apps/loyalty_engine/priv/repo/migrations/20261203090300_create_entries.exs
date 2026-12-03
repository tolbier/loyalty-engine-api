defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CreateEntries do
  use Ecto.Migration

  def change do
    create table(:entries) do
      add :transaction_id, references(:transactions, on_delete: :restrict), null: false
      # The entry's currency is its account's program currency.
      add :account_id, references(:accounts, on_delete: :restrict), null: false
      add :amount, :bigint, null: false

      timestamps(type: :utc_datetime_usec, updated_at: false)
    end

    create index(:entries, [:transaction_id])
    # A system account's balance is the sum of its entries (D27).
    create index(:entries, [:account_id])

    create constraint(:entries, :entries_amount_not_zero, check: "amount <> 0")
  end
end
