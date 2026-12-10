defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.AddImportWebhookEvents do
  @moduledoc """
  Lets a webhook event notify the end of an import (D68): an event has either
  the transaction of a movement or an import, as its type says.
  """

  use Ecto.Migration

  @movements "'transaction.earned', 'transaction.redeemed', 'transaction.reversed'"

  def change do
    execute(
      "ALTER TABLE webhook_events ALTER COLUMN transaction_id DROP NOT NULL",
      "ALTER TABLE webhook_events ALTER COLUMN transaction_id SET NOT NULL"
    )

    alter table(:webhook_events) do
      add :import_id,
          references(:imports, column: :public_id, type: :uuid, on_delete: :restrict)
    end

    # One event per import.
    create unique_index(:webhook_events, [:import_id])

    # Dropping a constraint cannot be reversed by itself.
    execute(
      "ALTER TABLE webhook_events DROP CONSTRAINT type_is_known",
      "ALTER TABLE webhook_events ADD CONSTRAINT type_is_known CHECK (type IN (#{@movements}))"
    )

    execute(
      "ALTER TABLE webhook_events ADD CONSTRAINT type_is_known CHECK (type IN (#{@movements}, 'import.completed'))",
      "ALTER TABLE webhook_events DROP CONSTRAINT type_is_known"
    )

    create constraint(:webhook_events, :subject_is_of_type,
             check: """
             num_nonnulls(transaction_id, import_id) = 1
             AND (type = 'import.completed') = (import_id IS NOT NULL)
             """
           )
  end
end
