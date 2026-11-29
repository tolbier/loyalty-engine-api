defmodule LoyaltyEngine.Health do
  @moduledoc """
  Public facade of the health capability. It reports whether the system is
  ready to serve requests.
  """

  # Health depends on no business context.
  use Boundary, deps: [LoyaltyEngine.Infrastructure], exports: []

  alias LoyaltyEngine.Health.UseCases.CheckReadiness

  @doc """
  Checks readiness: `:ok` when the database can be queried within the configured
  time limit, or `{:error, :unavailable}` otherwise.
  """
  @spec check_readiness() :: CheckReadiness.readiness()
  defdelegate check_readiness, to: CheckReadiness, as: :call
end
