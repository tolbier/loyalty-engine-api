defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CreateEnrolments do
  use Ecto.Migration

  # The demo partner of the partners migration, which enrols the existing members.
  @demo_partner_id "00000000-0000-4000-8000-000000000001"

  def up do
    create table(:enrolments) do
      add :partner_id,
          references(:partners, column: :public_id, type: :uuid, on_delete: :restrict),
          null: false

      add :member_id, references(:members, on_delete: :restrict), null: false
      add :customer_reference, :text, null: false
      add :name, :text, null: false
      add :email, :text, null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:enrolments, [:partner_id, :customer_reference])
    create unique_index(:enrolments, [:partner_id, :member_id])
    create index(:enrolments, [:member_id])

    create constraint(:enrolments, :enrolments_customer_reference_length,
             check: "char_length(customer_reference) BETWEEN 1 AND 100"
           )

    create constraint(:enrolments, :enrolments_name_length,
             check: "char_length(name) BETWEEN 1 AND 100"
           )

    # Every existing member becomes a customer of the demo partner, referenced
    # by their public id, with the name and email they were registered with.
    execute """
    INSERT INTO enrolments
      (partner_id, member_id, customer_reference, name, email, inserted_at, updated_at)
    SELECT '#{@demo_partner_id}', id, public_id::text, name, email, inserted_at, updated_at
    FROM members
    """

    alter table(:members) do
      remove :name
    end
  end

  def down do
    alter table(:members) do
      add :name, :text
    end

    execute """
    UPDATE members SET name = enrolments.name
    FROM (SELECT DISTINCT ON (member_id) member_id, name FROM enrolments ORDER BY member_id, id)
      AS enrolments
    WHERE enrolments.member_id = members.id
    """

    execute "UPDATE members SET name = 'Member' WHERE name IS NULL"
    execute "ALTER TABLE members ALTER COLUMN name SET NOT NULL"

    create constraint(:members, :members_name_length,
             check: "char_length(name) BETWEEN 1 AND 100"
           )

    drop table(:enrolments)
  end
end
