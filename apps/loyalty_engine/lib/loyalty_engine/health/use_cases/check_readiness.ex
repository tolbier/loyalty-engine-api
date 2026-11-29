defmodule LoyaltyEngine.Health.UseCases.CheckReadiness do
  @moduledoc """
  Use case that checks whether the system is ready to serve requests: the
  database must answer within the configured time limit.
  """

  alias LoyaltyEngine.Health.Ports.DatabaseChecker
  alias LoyaltyEngine.Infrastructure.Config

  @typedoc "Result of a readiness check."
  @type readiness :: :ok | {:error, :unavailable}

  @doc """
  Checks the database through the `database_checker` configured for
  `LoyaltyEngine.Health`, with its `readiness_time_limit_ms`.
  """
  @spec call() :: readiness()
  def call, do: database_checker().check(readiness_time_limit_ms())

  @spec database_checker() :: DatabaseChecker.t()
  defp database_checker, do: Config.fetch!(LoyaltyEngine.Health, :database_checker)

  @spec readiness_time_limit_ms() :: pos_integer()
  defp readiness_time_limit_ms,
    do: Config.fetch!(LoyaltyEngine.Health, :readiness_time_limit_ms)
end
