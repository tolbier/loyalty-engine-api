defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.RecordLastSignIn do
  @moduledoc """
  Records when each user last signed in (D64), and fills it in for the users
  who have a session from their latest one.
  """

  use Ecto.Migration

  def up do
    alter table(:users) do
      add :last_signed_in_at, :utc_datetime_usec
    end

    execute """
    UPDATE users SET last_signed_in_at = sessions.latest
    FROM (
      SELECT user_id, max(inserted_at) AS latest
      FROM users_tokens WHERE context = 'session' GROUP BY user_id
    ) AS sessions
    WHERE users.id = sessions.user_id
    """
  end

  def down do
    alter table(:users) do
      remove :last_signed_in_at
    end
  end
end
