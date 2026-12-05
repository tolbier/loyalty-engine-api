defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CreatePartners do
  use Ecto.Migration

  # Partners own programs and users (D42, D45). The demo partner, with a fixed
  # public id, owns the demo program and serves the requests that carry no
  # partner until step 7.9 requires one.
  @demo_partner_id "00000000-0000-4000-8000-000000000001"

  def up do
    create table(:partners) do
      add :public_id, :uuid, null: false
      add :name, :text, null: false

      timestamps(type: :utc_datetime_usec, updated_at: false)
    end

    create unique_index(:partners, [:public_id])
    create unique_index(:partners, ["lower(name)"], name: :partners_lower_name_index)

    create constraint(:partners, :partners_name_length,
             check: "char_length(name) BETWEEN 1 AND 100"
           )

    execute """
    INSERT INTO partners (public_id, name, inserted_at)
    VALUES ('#{@demo_partner_id}', 'Demo partner', now())
    """

    # A context refers to another context's entity by its public id (D19).
    alter table(:programs) do
      add :partner_id,
          references(:partners, column: :public_id, type: :uuid, on_delete: :restrict)
    end

    execute "UPDATE programs SET partner_id = '#{@demo_partner_id}'"
    execute "ALTER TABLE programs ALTER COLUMN partner_id SET NOT NULL"
    create index(:programs, [:partner_id])

    alter table(:users) do
      add :partner_id,
          references(:partners, column: :public_id, type: :uuid, on_delete: :restrict)
    end

    create index(:users, [:partner_id])
  end

  def down do
    alter table(:users), do: remove(:partner_id)
    alter table(:programs), do: remove(:partner_id)
    drop table(:partners)
  end
end
