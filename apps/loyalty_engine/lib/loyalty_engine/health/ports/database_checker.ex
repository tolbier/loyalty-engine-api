defmodule LoyaltyEngine.Health.Ports.DatabaseChecker do
  @moduledoc """
  Outbound port that reports whether the database can be queried now.

  An implementation must return within the given time limit, including the wait
  for a connection, and must not raise when the database is unavailable.
  """

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Returns `:ok` if a query succeeds within `time_limit_ms`, or
  `{:error, :unavailable}` otherwise.
  """
  @callback check(time_limit_ms :: pos_integer()) :: :ok | {:error, :unavailable}
end
