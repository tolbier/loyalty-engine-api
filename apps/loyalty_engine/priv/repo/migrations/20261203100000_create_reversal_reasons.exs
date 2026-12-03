defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CreateReversalReasons do
  use Ecto.Migration

  # The catalog of reasons a reversal can give (D32). Reasons are added, never
  # renamed or deleted, because immutable transactions refer to them forever.

  def up do
    create table(:reversal_reasons, primary_key: false) do
      add :code, :text, primary_key: true
      add :name, :text, null: false

      timestamps(type: :utc_datetime_usec, updated_at: false)
    end

    create constraint(:reversal_reasons, :reversal_reasons_code_format,
             check: "code ~ '^[a-z][a-z_]{0,49}$'"
           )

    create constraint(:reversal_reasons, :reversal_reasons_name_length,
             check: "char_length(name) BETWEEN 1 AND 100"
           )

    execute """
    INSERT INTO reversal_reasons (code, name, inserted_at) VALUES
      ('refund', 'The purchase was refunded', now()),
      ('reward_not_delivered', 'The reward was not delivered', now()),
      ('correction', 'A mistake of the partner or an operator', now()),
      ('fraud', 'The movement was fraudulent', now()),
      ('other', 'Any other reason', now())
    """
  end

  def down do
    drop table(:reversal_reasons)
  end
end
