defmodule LoyaltyEngine.Infrastructure.Config do
  @moduledoc """
  Reads the configuration of a capability, such as the adapter of a port or a
  setting. Each capability is configured under its own module, for example:

      config :loyalty_engine, LoyaltyEngine.Health,
        database_checker: LoyaltyEngine.Health.Adapters.Ecto.DatabaseChecker,
        readiness_time_limit_ms: 2_000

  Facades call `fetch!/2` on each call, so tests can replace a value.
  """

  @doc """
  Returns the value of `key` configured under `capability`. Raises if the
  capability or the key is not configured, because that is a wiring error.
  """
  @spec fetch!(module(), atom()) :: term()
  def fetch!(capability, key) do
    :loyalty_engine
    |> Application.fetch_env!(capability)
    |> Keyword.fetch!(key)
  end
end
