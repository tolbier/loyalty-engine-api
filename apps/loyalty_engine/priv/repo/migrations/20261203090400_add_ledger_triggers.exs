defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.AddLedgerTriggers do
  use Ecto.Migration

  # The ledger's invariants that span rows or forbid changes, enforced by the
  # database for any writer (D24, step 6.7). The changesets check the same
  # rules first, with errors per field.

  def up do
    # A transaction has entries, and they sum to zero per currency. The check is
    # deferred to the commit, after all the transaction's entries are inserted.
    execute """
    CREATE FUNCTION ledger_assert_balanced(checked_id bigint) RETURNS void
    LANGUAGE plpgsql AS $$
    BEGIN
      IF NOT EXISTS (SELECT 1 FROM entries WHERE transaction_id = checked_id) THEN
        RAISE EXCEPTION 'transaction % has no entries', checked_id
          USING ERRCODE = 'check_violation';
      END IF;

      IF EXISTS (
        SELECT 1
        FROM entries e
        JOIN accounts a ON a.id = e.account_id
        JOIN programs p ON p.id = a.program_id
        WHERE e.transaction_id = checked_id
        GROUP BY p.currency
        HAVING sum(e.amount) <> 0
      ) THEN
        RAISE EXCEPTION 'the entries of transaction % do not sum to zero per currency', checked_id
          USING ERRCODE = 'check_violation';
      END IF;
    END;
    $$
    """

    execute """
    CREATE FUNCTION ledger_check_transaction_balanced() RETURNS trigger
    LANGUAGE plpgsql AS $$
    BEGIN
      PERFORM ledger_assert_balanced(NEW.id);
      RETURN NULL;
    END;
    $$
    """

    execute """
    CREATE FUNCTION ledger_check_entry_balanced() RETURNS trigger
    LANGUAGE plpgsql AS $$
    BEGIN
      PERFORM ledger_assert_balanced(NEW.transaction_id);
      RETURN NULL;
    END;
    $$
    """

    execute """
    CREATE CONSTRAINT TRIGGER transactions_balanced
    AFTER INSERT ON transactions
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION ledger_check_transaction_balanced()
    """

    execute """
    CREATE CONSTRAINT TRIGGER entries_balanced
    AFTER INSERT ON entries
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION ledger_check_entry_balanced()
    """

    # Transactions and entries are immutable: a mistake is corrected with a
    # compensating transaction.
    execute """
    CREATE FUNCTION ledger_reject_change() RETURNS trigger
    LANGUAGE plpgsql AS $$
    BEGIN
      RAISE EXCEPTION '% rows are immutable', TG_TABLE_NAME
        USING ERRCODE = 'restrict_violation';
    END;
    $$
    """

    for table <- ["transactions", "entries"] do
      execute """
      CREATE TRIGGER #{table}_immutable
      BEFORE UPDATE OR DELETE ON #{table}
      FOR EACH ROW EXECUTE FUNCTION ledger_reject_change()
      """

      execute """
      CREATE TRIGGER #{table}_not_truncated
      BEFORE TRUNCATE ON #{table}
      FOR EACH STATEMENT EXECUTE FUNCTION ledger_reject_change()
      """
    end
  end

  def down do
    for table <- ["transactions", "entries"] do
      execute "DROP TRIGGER #{table}_not_truncated ON #{table}"
      execute "DROP TRIGGER #{table}_immutable ON #{table}"
    end

    execute "DROP FUNCTION ledger_reject_change()"
    execute "DROP TRIGGER entries_balanced ON entries"
    execute "DROP TRIGGER transactions_balanced ON transactions"
    execute "DROP FUNCTION ledger_check_entry_balanced()"
    execute "DROP FUNCTION ledger_check_transaction_balanced()"
    execute "DROP FUNCTION ledger_assert_balanced(bigint)"
  end
end
