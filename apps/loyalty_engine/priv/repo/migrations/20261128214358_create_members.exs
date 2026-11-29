defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CreateMembers do
  use Ecto.Migration

  def change do
    create table(:members) do
      add :public_id, :uuid, null: false
      add :name, :text, null: false
      add :email, :text, null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:members, [:public_id])
    create unique_index(:members, ["lower(email)"], name: :members_lower_email_index)

    create constraint(:members, :members_name_length,
             check: "char_length(name) BETWEEN 1 AND 100"
           )
  end
end
