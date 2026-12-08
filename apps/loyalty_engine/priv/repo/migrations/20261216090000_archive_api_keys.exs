defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.ArchiveApiKeys do
  use Ecto.Migration

  # A partner deletes a revoked key for good by archiving it: the row stays,
  # since transactions name the key that moved them (D58), but no list shows
  # it again. Only a revoked key is archived.
  def change do
    alter table(:api_keys) do
      add :archived_at, :utc_datetime_usec
    end

    create constraint(:api_keys, :archived_after_revoked,
             check: "archived_at IS NULL OR revoked_at IS NOT NULL"
           )
  end
end
