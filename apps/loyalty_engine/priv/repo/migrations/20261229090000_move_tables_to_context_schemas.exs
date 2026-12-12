defmodule LoyaltyEngine.Infrastructure.Repo.Migrations.MoveTablesToContextSchemas do
  use Ecto.Migration

  # Each table moves to a schema named after its context, and drops the
  # prefix that repeated it (D69, step 11.10). SET SCHEMA keeps each table's
  # indexes, constraints, owned sequences, and triggers; the renamed tables'
  # are renamed after them, since changesets derive constraint names from the
  # table. The trigger functions move to their table's schema, and the ledger's
  # name the tables they read. Oban's tables and type move to an oban schema,
  # with their names; only Ecto's schema_migrations stays in public.

  @tables [
    {"members", "members", "members"},
    {"enrolments", "members", "enrolments"},
    {"wallets", "ledger", "wallets"},
    {"programs", "ledger", "programs"},
    {"accounts", "ledger", "accounts"},
    {"transactions", "ledger", "transactions"},
    {"entries", "ledger", "entries"},
    {"reversal_reasons", "ledger", "reversal_reasons"},
    {"users", "identity", "users"},
    {"users_tokens", "identity", "users_tokens"},
    {"api_keys", "identity", "api_keys"},
    {"user_members", "identity", "user_members"},
    {"partners", "partners", "partners"},
    {"audit_entries", "audit", "entries"},
    {"webhook_endpoints", "webhooks", "endpoints"},
    {"webhook_events", "webhooks", "events"},
    {"webhook_attempts", "webhooks", "attempts"},
    {"imports", "imports", "imports"},
    {"import_rows", "imports", "rows"},
    {"oban_jobs", "oban", "oban_jobs"},
    {"oban_peers", "oban", "oban_peers"}
  ]

  @schemas ~w(members ledger identity partners audit webhooks imports oban)

  # {old schema, old name, new schema, new name, argument types}
  @functions [
    {"public", "ledger_assert_balanced", "ledger", "assert_balanced", "bigint"},
    {"public", "ledger_check_transaction_balanced", "ledger", "check_transaction_balanced", ""},
    {"public", "ledger_check_entry_balanced", "ledger", "check_entry_balanced", ""},
    {"public", "ledger_reject_change", "ledger", "reject_change", ""},
    {"public", "ledger_note_new_transaction", "ledger", "note_new_transaction", ""},
    {"public", "ledger_reject_entry_of_committed_transaction", "ledger",
     "reject_entry_of_committed_transaction", ""},
    {"public", "audit_entries_append_only", "audit", "reject_change", ""},
    {"public", "reject_webhook_attempt_change", "webhooks", "reject_attempt_change", ""}
  ]

  # {schema, table, old name, new name}
  @triggers [
    {"audit", "entries", "audit_entries_append_only", "entries_append_only"},
    {"webhooks", "attempts", "webhook_attempts_append_only", "attempts_append_only"}
  ]

  def up do
    for schema <- @schemas, do: execute("CREATE SCHEMA #{schema}")

    execute "ALTER TYPE public.oban_job_state SET SCHEMA oban"

    for {table, schema, name} <- @tables do
      execute "ALTER TABLE public.#{table} SET SCHEMA #{schema}"

      if name != table do
        execute "ALTER TABLE #{schema}.#{table} RENAME TO #{name}"
        rename_prefixed(schema, name, "#{table}_", "#{name}_")
      end
    end

    for {schema, table, from, to} <- @triggers do
      execute "ALTER TRIGGER #{from} ON #{schema}.#{table} RENAME TO #{to}"
    end

    for {from_schema, from, to_schema, to, args} <- @functions do
      execute "ALTER FUNCTION #{from_schema}.#{from}(#{args}) SET SCHEMA #{to_schema}"
      execute "ALTER FUNCTION #{to_schema}.#{from}(#{args}) RENAME TO #{to}"
    end

    replace_ledger_functions(:ledger)
  end

  def down do
    for {from_schema, from, to_schema, to, args} <- @functions do
      execute "ALTER FUNCTION #{to_schema}.#{to}(#{args}) RENAME TO #{from}"
      execute "ALTER FUNCTION #{to_schema}.#{from}(#{args}) SET SCHEMA #{from_schema}"
    end

    replace_ledger_functions(:public)

    for {schema, table, from, to} <- @triggers do
      execute "ALTER TRIGGER #{to} ON #{schema}.#{table} RENAME TO #{from}"
    end

    for {table, schema, name} <- Enum.reverse(@tables) do
      if name != table do
        rename_prefixed(schema, name, "#{name}_", "#{table}_")
        execute "ALTER TABLE #{schema}.#{name} RENAME TO #{table}"
      end

      execute "ALTER TABLE #{schema}.#{table} SET SCHEMA public"
    end

    execute "ALTER TYPE oban.oban_job_state SET SCHEMA public"

    for schema <- Enum.reverse(@schemas), do: execute("DROP SCHEMA #{schema}")
  end

  # Renames the table's constraints, which renames the indexes behind them,
  # then its other indexes and its sequences, from one prefix to another.
  defp rename_prefixed(schema, table, from, to) do
    execute """
    DO $$
    DECLARE
      found record;
    BEGIN
      FOR found IN
        SELECT conname AS name FROM pg_constraint
        WHERE conrelid = '#{schema}.#{table}'::regclass AND starts_with(conname, '#{from}')
      LOOP
        EXECUTE format('ALTER TABLE #{schema}.#{table} RENAME CONSTRAINT %I TO %I',
          found.name, '#{to}' || substr(found.name, #{String.length(from) + 1}));
      END LOOP;

      FOR found IN
        SELECT c.relname AS name, c.relkind AS kind FROM pg_class c
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = '#{schema}' AND c.relkind IN ('i', 'S')
          AND starts_with(c.relname, '#{from}')
      LOOP
        EXECUTE format('ALTER %s #{schema}.%I RENAME TO %I',
          CASE found.kind WHEN 'i' THEN 'INDEX' ELSE 'SEQUENCE' END,
          found.name, '#{to}' || substr(found.name, #{String.length(from) + 1}));
      END LOOP;
    END;
    $$
    """
  end

  # The ledger's functions that read its tables or call each other: in the
  # ledger schema, with every name qualified; in public, as step 6.7 wrote
  # them, with the tables found through the search path.
  defp replace_ledger_functions(schema) do
    prefix = if schema == :ledger, do: "ledger.", else: ""

    execute """
    CREATE OR REPLACE FUNCTION #{function(schema, "assert_balanced")}(checked_id bigint)
    RETURNS void
    LANGUAGE plpgsql AS $$
    BEGIN
      IF NOT EXISTS (SELECT 1 FROM #{prefix}entries WHERE transaction_id = checked_id) THEN
        RAISE EXCEPTION 'transaction % has no entries', checked_id
          USING ERRCODE = 'check_violation';
      END IF;

      IF EXISTS (
        SELECT 1
        FROM #{prefix}entries e
        JOIN #{prefix}accounts a ON a.id = e.account_id
        JOIN #{prefix}programs p ON p.id = a.program_id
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

    for {function, id} <- [
          check_transaction_balanced: "NEW.id",
          check_entry_balanced: "NEW.transaction_id"
        ] do
      execute """
      CREATE OR REPLACE FUNCTION #{function(schema, function)}() RETURNS trigger
      LANGUAGE plpgsql AS $$
      BEGIN
        PERFORM #{function(schema, "assert_balanced")}(#{id});
        RETURN NULL;
      END;
      $$
      """
    end
  end

  defp function(:ledger, name), do: "ledger.#{name}"
  defp function(:public, name), do: "public.ledger_#{name}"
end
