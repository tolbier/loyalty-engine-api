defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CreatePrograms do
  use Ecto.Migration

  def change do
    create table(:programs) do
      add :public_id, :uuid, null: false
      add :name, :text, null: false
      # The program's currency of points; accounts take it from their program.
      add :currency, :text, null: false

      timestamps(type: :utc_datetime_usec, updated_at: false)
    end

    create unique_index(:programs, [:public_id])
    create unique_index(:programs, [:currency])

    create constraint(:programs, :programs_name_length,
             check: "char_length(name) BETWEEN 1 AND 100"
           )

    create constraint(:programs, :programs_currency_format,
             check: "currency ~ '^[A-Z0-9]{2,10}$'"
           )
  end
end
