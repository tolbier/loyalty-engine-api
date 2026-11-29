defmodule LoyaltyEngine.Infrastructure do
  @moduledoc """
  Shared infrastructure of the domain: the Ecto repository, the configuration
  reader, and the page of a collection. Capabilities use them; this boundary depends on no capability.
  """

  use Boundary, deps: [], exports: [Config, Page, Repo]
end
