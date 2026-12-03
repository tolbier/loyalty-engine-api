defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.AddReasonToTransactions do
  use Ecto.Migration

  # A reversal gives a reason from the catalog; other transactions give none
  # (D32). Adding a nullable column does not update the immutable rows.

  def change do
    alter table(:transactions) do
      add :reason,
          references(:reversal_reasons, column: :code, type: :text, on_delete: :restrict)
    end

    create constraint(:transactions, :transactions_reason,
             check: "(type = 'reversal') = (reason IS NOT NULL)"
           )
  end
end
