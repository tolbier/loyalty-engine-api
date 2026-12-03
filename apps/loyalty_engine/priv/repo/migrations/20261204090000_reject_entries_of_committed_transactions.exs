defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.RejectEntriesOfCommittedTransactions do
  use Ecto.Migration

  # Entries are recorded only with their transaction, in the same database
  # transaction (D29, step 6.15). Each inserted transaction id is noted in a
  # setting local to the database transaction, which PostgreSQL discards at
  # its end and on a rollback to a savepoint; an entry whose transaction is not
  # noted belongs to one committed earlier, and is rejected.

  def up do
    execute """
    CREATE FUNCTION ledger_note_new_transaction() RETURNS trigger
    LANGUAGE plpgsql AS $$
    BEGIN
      PERFORM set_config(
        'ledger.new_transactions',
        coalesce(current_setting('ledger.new_transactions', true), '') || ',' || NEW.id || ',',
        true
      );
      RETURN NULL;
    END;
    $$
    """

    execute """
    CREATE FUNCTION ledger_reject_entry_of_committed_transaction() RETURNS trigger
    LANGUAGE plpgsql AS $$
    BEGIN
      IF position(
           ',' || NEW.transaction_id || ','
           IN coalesce(current_setting('ledger.new_transactions', true), '')
         ) = 0 THEN
        RAISE EXCEPTION 'entries of transaction % can only be inserted with it', NEW.transaction_id
          USING ERRCODE = 'restrict_violation';
      END IF;

      RETURN NEW;
    END;
    $$
    """

    execute """
    CREATE TRIGGER transactions_noted
    AFTER INSERT ON transactions
    FOR EACH ROW EXECUTE FUNCTION ledger_note_new_transaction()
    """

    execute """
    CREATE TRIGGER entries_with_new_transaction
    BEFORE INSERT ON entries
    FOR EACH ROW EXECUTE FUNCTION ledger_reject_entry_of_committed_transaction()
    """
  end

  def down do
    execute "DROP TRIGGER entries_with_new_transaction ON entries"
    execute "DROP TRIGGER transactions_noted ON transactions"
    execute "DROP FUNCTION ledger_reject_entry_of_committed_transaction()"
    execute "DROP FUNCTION ledger_note_new_transaction()"
  end
end
