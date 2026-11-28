defmodule LoyaltyEngine.Health do
  @moduledoc """
  Public facade of the health capability. It reports whether the system is
  ready to serve requests, using the configured database checker adapter.
  """

  alias LoyaltyEngine.Health.Ports.DatabaseChecker
  alias LoyaltyEngine.Infrastructure.Config

  @typedoc "Result of a readiness check."
  @type readiness :: :ok | {:error, :unavailable}

  @doc """
  Checks readiness: `:ok` when the database can be queried within the configured
  time limit, or `{:error, :unavailable}` otherwise.
  """
  @spec check_readiness() :: readiness()
  def check_readiness, do: database_checker().check(readiness_time_limit_ms())

  @spec database_checker() :: DatabaseChecker.t()
  defp database_checker, do: Config.fetch!(__MODULE__, :database_checker)

  @spec readiness_time_limit_ms() :: pos_integer()
  defp readiness_time_limit_ms, do: Config.fetch!(__MODULE__, :readiness_time_limit_ms)
end
