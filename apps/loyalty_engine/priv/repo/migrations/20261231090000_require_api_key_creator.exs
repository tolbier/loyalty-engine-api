defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.RequireApiKeyCreator do
  @moduledoc """
  Requires the creator of every API key (D52, step 11.5). The keys made before
  step 7.17 have none: they are deleted for good, with everything they did,
  since this is a demo.

  - Their imports go, with their rows and their webhook events.
  - Their transactions go, with the reversals of them, in turn, their entries,
    their webhook events, and those events' attempts and pending jobs.
  - The member balances lose the deleted entries, so they stay the sum of the
    entries that remain. A balance that would become negative, because its
    points were already spent, stops the migration, and nothing changes.

  The immutability of transactions and entries, and the append-only attempts,
  are lifted for this deletion only, within the migration's transaction (an
  exception to D58). The deletion cannot be undone: `down` only makes the
  column nullable again.
  """

  use Ecto.Migration

  @lifted [
    {"ledger.transactions", "transactions_immutable"},
    {"ledger.entries", "entries_immutable"},
    {"webhooks.attempts", "attempts_append_only"}
  ]

  def up do
    collect_doomed()
    refuse_unsafe_deletion()

    for {table, trigger} <- @lifted,
        do: execute("ALTER TABLE #{table} DISABLE TRIGGER #{trigger}")

    delete_doomed()

    for {table, trigger} <- @lifted, do: execute("ALTER TABLE #{table} ENABLE TRIGGER #{trigger}")

    alter table(:api_keys, prefix: "identity") do
      modify :created_by_user_id, :uuid, null: false
    end
  end

  def down do
    alter table(:api_keys, prefix: "identity") do
      modify :created_by_user_id, :uuid, null: true
    end
  end

  # What goes, in temporary tables dropped when the transaction ends.
  defp collect_doomed do
    execute """
    CREATE TEMP TABLE doomed_keys ON COMMIT DROP AS
    SELECT public_id FROM identity.api_keys WHERE created_by_user_id IS NULL
    """

    execute """
    CREATE TEMP TABLE doomed_imports ON COMMIT DROP AS
    SELECT id, public_id FROM imports.imports
    WHERE acted_by_api_key_id IN (SELECT public_id FROM doomed_keys)
    """

    # The keys' transactions, those their imports applied, and every reversal
    # of one of them, in turn.
    execute """
    CREATE TEMP TABLE doomed_transactions ON COMMIT DROP AS
    WITH RECURSIVE doomed AS (
      SELECT id, public_id FROM ledger.transactions
      WHERE acted_by_api_key_id IN (SELECT public_id FROM doomed_keys)
         OR public_id IN (
           SELECT transaction_id FROM imports.rows
           WHERE import_id IN (SELECT id FROM doomed_imports)
         )
      UNION
      SELECT reversal.id, reversal.public_id
      FROM ledger.transactions reversal JOIN doomed ON reversal.reverses_id = doomed.id
    )
    SELECT * FROM doomed
    """

    execute """
    CREATE TEMP TABLE doomed_events ON COMMIT DROP AS
    SELECT id FROM webhooks.events
    WHERE transaction_id IN (SELECT public_id FROM doomed_transactions)
       OR import_id IN (SELECT public_id FROM doomed_imports)
    """
  end

  # Stops before changing anything when the deletion would break the ledger or
  # an import that stays.
  defp refuse_unsafe_deletion do
    execute """
    DO $$
    BEGIN
      IF EXISTS (
        SELECT 1 FROM ledger.entries e
        JOIN ledger.accounts a ON a.id = e.account_id
        WHERE a.kind = 'member' AND e.transaction_id IN (SELECT id FROM doomed_transactions)
        GROUP BY a.id, a.balance
        HAVING a.balance - sum(e.amount) < 0
      ) THEN
        RAISE EXCEPTION 'deleting the transactions of the keys without a creator would make a balance negative';
      END IF;

      IF EXISTS (
        SELECT 1 FROM imports.rows
        WHERE transaction_id IN (SELECT public_id FROM doomed_transactions)
          AND import_id NOT IN (SELECT id FROM doomed_imports)
      ) THEN
        RAISE EXCEPTION 'an import that stays applied a transaction of a key without a creator';
      END IF;
    END
    $$
    """
  end

  defp delete_doomed do
    execute """
    DELETE FROM oban.oban_jobs
    WHERE worker = 'LoyaltyEngine.Webhooks.Adapters.Oban.DeliveryWorker'
      AND (args ->> 'event_id')::bigint IN (SELECT id FROM doomed_events)
    """

    execute "DELETE FROM webhooks.attempts WHERE event_id IN (SELECT id FROM doomed_events)"
    execute "DELETE FROM webhooks.events WHERE id IN (SELECT id FROM doomed_events)"
    execute "DELETE FROM imports.rows WHERE import_id IN (SELECT id FROM doomed_imports)"
    execute "DELETE FROM imports.imports WHERE id IN (SELECT id FROM doomed_imports)"

    execute """
    UPDATE ledger.accounts a SET balance = a.balance - d.amount
    FROM (
      SELECT account_id, sum(amount) AS amount FROM ledger.entries
      WHERE transaction_id IN (SELECT id FROM doomed_transactions)
      GROUP BY account_id
    ) d
    WHERE a.id = d.account_id AND a.kind = 'member'
    """

    execute "DELETE FROM ledger.entries WHERE transaction_id IN (SELECT id FROM doomed_transactions)"

    # A reversal goes before the transaction it reverses, which it references.
    execute """
    DO $$
    BEGIN
      LOOP
        DELETE FROM ledger.transactions t
        WHERE t.id IN (SELECT id FROM doomed_transactions)
          AND NOT EXISTS (SELECT 1 FROM ledger.transactions r WHERE r.reverses_id = t.id);

        EXIT WHEN NOT FOUND;
      END LOOP;
    END
    $$
    """

    execute "DELETE FROM identity.api_keys WHERE public_id IN (SELECT public_id FROM doomed_keys)"
  end
end
