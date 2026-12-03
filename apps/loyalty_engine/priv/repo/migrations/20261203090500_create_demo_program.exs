defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.CreateDemoProgram do
  use Ecto.Migration

  # Section 6 runs with one demo program and its system accounts (D24). Section
  # 7 adds partners and their programs.

  def up do
    execute """
    WITH program AS (
      INSERT INTO programs (public_id, name, currency, inserted_at)
      VALUES (gen_random_uuid(), 'Demo program', 'DEMO', now())
      RETURNING id
    )
    INSERT INTO accounts (public_id, program_id, kind, inserted_at, updated_at)
    SELECT gen_random_uuid(), program.id, kind, now(), now()
    FROM program, (VALUES ('issuance'), ('redemption')) AS kinds(kind)
    """
  end

  def down do
    execute """
    DELETE FROM accounts
    WHERE program_id = (SELECT id FROM programs WHERE currency = 'DEMO')
    """

    execute "DELETE FROM programs WHERE currency = 'DEMO'"
  end
end
