defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.AddAuditEntryDetails do
  use Ecto.Migration

  # Each entry's details as they were when it occurred (D58); earlier entries
  # have none.
  def change do
    alter table(:audit_entries) do
      add :details, :map, null: false, default: %{}
    end
  end
end
