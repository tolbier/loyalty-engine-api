defmodule LoyaltyEngine.Release do
  @moduledoc """
  Tasks run from a release, where Mix is not available. The deployment runs
  `migrate/0` before starting the new version:

      bin/loyalty_engine_api eval "LoyaltyEngine.Release.migrate()"

  An operator creates the first user, who can then sign in (D42):

      bin/loyalty_engine_api eval 'LoyaltyEngine.Release.create_user("ada@example.com", operator: true)'
  """

  alias LoyaltyEngine.Identity
  alias LoyaltyEngine.Infrastructure.Repo

  @app :loyalty_engine

  @doc "Runs the pending migrations of the repository and returns their versions."
  @spec migrate() :: [non_neg_integer()]
  def migrate do
    Application.load(@app)
    {:ok, versions, _apps} = Ecto.Migrator.with_repo(Repo, &Ecto.Migrator.run(&1, :up, all: true))
    versions
  end

  @doc """
  Creates a user from a release, with the repository started only for it,
  and prints the result.
  """
  @spec create_user(String.t(), keyword()) :: :ok | {:error, String.t()}
  def create_user(email, opts \\ []) do
    Application.load(@app)

    {:ok, result, _apps} =
      Ecto.Migrator.with_repo(Repo, fn _repo -> register_user(email, opts) end)

    case result do
      {:ok, message} -> IO.puts(message)
      {:error, message} -> {:error, message}
    end
  end

  @doc """
  Registers a user, as an operator with `operator: true`, and describes the
  result for a person. Used by `create_user/2` and the Mix task.
  """
  @spec register_user(String.t(), keyword()) :: {:ok, String.t()} | {:error, String.t()}
  def register_user(email, opts) do
    case Identity.register_user(%{email: email, operator: Keyword.get(opts, :operator, false)}) do
      {:ok, user} ->
        roles = user |> Identity.roles() |> Enum.map_join(", ", &to_string/1)

        {:ok,
         "Created the user #{user.email} with roles: #{if roles == "", do: "none", else: roles}"}

      {:error, :email_taken} ->
        {:error, "The email is already used by another user"}

      {:error, {:invalid, errors}} ->
        {:error,
         "Invalid user: " <>
           Enum.map_join(errors, ", ", fn {field, code} -> "#{field} #{code}" end)}
    end
  end
end
