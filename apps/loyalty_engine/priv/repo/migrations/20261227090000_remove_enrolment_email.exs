defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.RemoveEnrolmentEmail do
  @moduledoc """
  Removes the email of an enrolment, which repeats its member's (D46). Rolling
  back copies it from the members, in their case.
  """

  use Ecto.Migration

  def up do
    alter table(:enrolments) do
      remove :email
    end
  end

  def down do
    alter table(:enrolments) do
      add :email, :text
    end

    execute """
    UPDATE enrolments SET email = members.email
    FROM members
    WHERE members.id = enrolments.member_id
    """

    execute "ALTER TABLE enrolments ALTER COLUMN email SET NOT NULL"
  end
end
