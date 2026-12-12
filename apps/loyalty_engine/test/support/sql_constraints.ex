defmodule LoyaltyEngine.SqlConstraints do
  @moduledoc """
  Runs a statement directly against the database in a savepoint, so its failure
  does not abort the test's sandbox transaction, and returns the PostgreSQL
  error code. It checks constraints that protect data from any writer.
  """

  alias LoyaltyEngine.Infrastructure.Repo

  def error_code(sql, params) do
    {:error, %Postgrex.Error{postgres: %{code: code}}} =
      Repo.transaction(fn ->
        case Repo.query(sql, params) do
          {:ok, _result} -> :accepted
          {:error, error} -> Repo.rollback(error)
        end
      end)

    code
  end

  @doc """
  Runs `fun` in a savepoint, then checks the deferred constraints at once, as a
  commit would, and returns the PostgreSQL error code, or `:accepted`.
  """
  def error_code_at_commit(fun) do
    result =
      Repo.transaction(fn ->
        fun.()

        case Repo.query("SET CONSTRAINTS ALL IMMEDIATE") do
          {:ok, _result} -> :accepted
          {:error, error} -> Repo.rollback(error)
        end
      end)

    case result do
      {:ok, :accepted} -> :accepted
      {:error, %Postgrex.Error{postgres: %{code: code}}} -> code
    end
  end

  def count(table) do
    %{rows: [[count]]} = Repo.query!("SELECT count(*) FROM #{table}")
    count
  end

  # Returns the public id, which other contexts use to refer to the member.
  def insert_member!(email) do
    %{rows: [[public_id]]} =
      Repo.query!(
        "INSERT INTO members.members (public_id, email, inserted_at, updated_at) " <>
          "VALUES (gen_random_uuid(), $1, now(), now()) RETURNING public_id",
        [email]
      )

    Ecto.UUID.load!(public_id)
  end

  def insert_wallet!(member_id) do
    one!(
      "INSERT INTO ledger.wallets (public_id, member_id, inserted_at) " <>
        "VALUES (gen_random_uuid(), $1, now()) RETURNING id",
      [Ecto.UUID.dump!(member_id)]
    )
  end

  # A program belongs to the demo partner unless the test gives another.
  def insert_program!(currency, partner_id \\ LoyaltyEngine.Partners.demo_partner_id()) do
    one!(
      "INSERT INTO ledger.programs (public_id, partner_id, name, currency, inserted_at) " <>
        "VALUES (gen_random_uuid(), $2, 'Program', $1, now()) RETURNING id",
      [currency, Ecto.UUID.dump!(partner_id)]
    )
  end

  def insert_partner!(name) do
    %{rows: [[public_id]]} =
      Repo.query!(
        "INSERT INTO partners.partners (public_id, name, inserted_at) " <>
          "VALUES (gen_random_uuid(), $1, now()) RETURNING public_id",
        [name]
      )

    Ecto.UUID.load!(public_id)
  end

  # Returns the public id, by which the ledger records who acted (D52).
  def insert_user!(email) do
    %{rows: [[public_id]]} =
      Repo.query!(
        "INSERT INTO identity.users (public_id, email, operator, inserted_at, updated_at) " <>
          "VALUES (gen_random_uuid(), $1, false, now(), now()) RETURNING public_id",
        [email]
      )

    Ecto.UUID.load!(public_id)
  end

  # Returns the public id of a key of the partner, created by a new user.
  def insert_api_key!(partner_id \\ LoyaltyEngine.Partners.demo_partner_id()) do
    creator = insert_user!("key-creator-#{System.unique_integer([:positive])}@example.com")

    %{rows: [[public_id]]} =
      Repo.query!(
        "INSERT INTO identity.api_keys " <>
          "(public_id, partner_id, lookup_id, secret_hash, name, created_by_user_id, inserted_at) " <>
          "VALUES (gen_random_uuid(), $1, md5(random()::text), '\\x00', 'Key', $2, now()) " <>
          "RETURNING public_id",
        [Ecto.UUID.dump!(partner_id), Ecto.UUID.dump!(creator)]
      )

    Ecto.UUID.load!(public_id)
  end

  def insert_member_account!(program_id, wallet_id, balance \\ 0) do
    one!(
      "INSERT INTO ledger.accounts (public_id, program_id, kind, wallet_id, balance, inserted_at, updated_at) " <>
        "VALUES (gen_random_uuid(), $1, 'member', $2, $3, now(), now()) RETURNING id",
      [program_id, wallet_id, balance]
    )
  end

  def insert_system_account!(program_id, kind) do
    one!(
      "INSERT INTO ledger.accounts (public_id, program_id, kind, inserted_at, updated_at) " <>
        "VALUES (gen_random_uuid(), $1, $2, now(), now()) RETURNING id",
      [program_id, kind]
    )
  end

  # A reversal gets the reason `correction`, so the reason check passes.
  @insert_transaction "INSERT INTO ledger.transactions " <>
                        "(public_id, type, idempotency_key, request_fingerprint, reverses_id, reason, inserted_at) " <>
                        "VALUES (gen_random_uuid(), $1, $2, $3, $4, " <>
                        "CASE WHEN $1 = 'reversal' THEN 'correction' END, now()) RETURNING id"

  def insert_transaction_sql, do: @insert_transaction

  def insert_transaction!(key, type \\ "earn", reverses_id \\ nil) do
    one!(@insert_transaction, [type, key, :crypto.hash(:sha256, key), reverses_id])
  end

  @insert_entry "INSERT INTO ledger.entries (transaction_id, account_id, amount, inserted_at) " <>
                  "VALUES ($1, $2, $3, now()) RETURNING id"

  def insert_entry_sql, do: @insert_entry

  def insert_entry!(transaction_id, account_id, amount) do
    one!(@insert_entry, [transaction_id, account_id, amount])
  end

  defp one!(sql, params) do
    %{rows: [[value]]} = Repo.query!(sql, params)
    value
  end
end
