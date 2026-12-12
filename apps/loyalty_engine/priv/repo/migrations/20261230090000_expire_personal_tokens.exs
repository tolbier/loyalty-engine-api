defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.ExpirePersonalTokens do
  @moduledoc """
  Gives every personal token an expiry, and only those tokens (D42, step
  11.4). The tokens made before it expire 24 hours after the migration.
  """

  use Ecto.Migration

  def change do
    alter table(:users_tokens, prefix: "identity") do
      add :expires_at, :utc_datetime_usec
    end

    execute(
      """
      UPDATE identity.users_tokens SET expires_at = now() + interval '24 hours'
      WHERE context = 'personal'
      """,
      ""
    )

    create constraint(:users_tokens, :users_tokens_personal_expiry,
             prefix: "identity",
             check: "(context = 'personal') = (expires_at IS NOT NULL)"
           )
  end
end
