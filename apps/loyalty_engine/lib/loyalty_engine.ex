defmodule LoyaltyEngine do
  @moduledoc """
  The domain of Loyalty Engine: business rules, contexts, ports, and their
  persistence adapters. Its only public capability so far is `Health`.
  """

  # The API application is checked explicitly: Boundary only checks an
  # application that a boundary depends on or lists here.
  use Boundary,
    deps: [],
    exports: [Health, Members, Ledger, Identity, Partners, Audit, Webhooks, Imports, Settings],
    check: [apps: [:loyalty_engine_api]]
end
