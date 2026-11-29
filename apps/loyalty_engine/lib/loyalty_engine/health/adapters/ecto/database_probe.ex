defmodule LoyaltyEngine.Health.Adapters.Ecto.DatabaseProbe do
  @moduledoc """
  Ecto database probe, which implements the `DatabaseChecker` port. It runs
  `SELECT 1` through `LoyaltyEngine.Infrastructure.Repo` and gives up after the
  given time limit.

  The query runs in a task because the query `:timeout` does not bound the wait
  for a free connection, which can take longer while the pool reconnects.
  """

  @behaviour LoyaltyEngine.Health.Ports.DatabaseChecker

  alias LoyaltyEngine.Infrastructure.Repo

  @impl true
  @spec check(pos_integer()) :: :ok | {:error, :unavailable}
  def check(time_limit_ms) do
    task = Task.async(&query_database/0)

    case Task.yield(task, time_limit_ms) || Task.shutdown(task, :brutal_kill) do
      {:ok, :ok} -> :ok
      _unavailable_or_too_slow -> {:error, :unavailable}
    end
  end

  # Connection failures, such as an unavailable database or no free connection,
  # are returned as errors, not raised.
  defp query_database do
    case Repo.query("SELECT 1") do
      {:ok, _result} -> :ok
      {:error, _reason} -> {:error, :unavailable}
    end
  end
end
