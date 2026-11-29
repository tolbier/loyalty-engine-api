defmodule LoyaltyEngine.Infrastructure do
  @moduledoc """
  Shared infrastructure of the domain: the Ecto repository and the configuration
  reader. Capabilities use them; this boundary depends on no capability.
  """

  use Boundary, deps: [], exports: [Config, Repo]
end
