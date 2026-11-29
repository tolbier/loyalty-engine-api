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

  def count(table) do
    %{rows: [[count]]} = Repo.query!("SELECT count(*) FROM #{table}")
    count
  end

  def insert_member!(email) do
    %{rows: [[id]]} =
      Repo.query!(
        "INSERT INTO members (public_id, name, email, inserted_at, updated_at) " <>
          "VALUES (gen_random_uuid(), 'Member', $1, now(), now()) RETURNING id",
        [email]
      )

    id
  end
end
