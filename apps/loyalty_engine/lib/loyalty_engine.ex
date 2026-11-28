defmodule LoyaltyEngine do
  @moduledoc """
  The domain of Loyalty Engine: business rules, contexts, ports, and their
  persistence adapters. It has no contexts yet.
  """

  # The API application is checked explicitly: Boundary only checks an
  # application that a boundary depends on or lists here.
  use Boundary, deps: [], exports: [], check: [apps: [:loyalty_engine_api]]
end
