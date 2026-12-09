defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.AddUserMembers do
  @moduledoc """
  Links users to the members they are (D67): a user may be several members,
  and a member is at most one user.
  """

  use Ecto.Migration

  def change do
    create table(:user_members) do
      add :user_id, references(:users, on_delete: :delete_all), null: false

      add :member_id,
          references(:members, column: :public_id, type: :uuid, on_delete: :delete_all),
          null: false

      timestamps(type: :utc_datetime_usec, updated_at: false)
    end

    create unique_index(:user_members, [:member_id])
    create index(:user_members, [:user_id])
  end
end
