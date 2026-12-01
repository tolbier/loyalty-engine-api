defmodule LoyaltyEngine.Release do
  @moduledoc """
  Tasks run from a release, where Mix is not available. The deployment runs
  `migrate/0` before starting the new version:

      bin/loyalty_engine_api eval "LoyaltyEngine.Release.migrate()"
  """

  alias LoyaltyEngine.Infrastructure.Repo

  @app :loyalty_engine

  @doc "Runs the pending migrations of the repository and returns their versions."
  @spec migrate() :: [non_neg_integer()]
  def migrate do
    Application.load(@app)
    {:ok, versions, _apps} = Ecto.Migrator.with_repo(Repo, &Ecto.Migrator.run(&1, :up, all: true))
    versions
  end
end
