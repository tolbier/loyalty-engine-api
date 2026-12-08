defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.AddObanJobs do
  use Ecto.Migration

  # Oban's jobs table, where the webhook deliveries wait and retry (D62).
  def up, do: Oban.Migration.up(version: 14)

  def down, do: Oban.Migration.down(version: 1)
end
