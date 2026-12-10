defmodule LoyaltyEngine.Bridges do
  @moduledoc """
  Bridges between contexts: adapters that implement a context's port by
  calling another context's facade, so neither context knows the other. Each
  enters a context only through its facade.
  """

  use Boundary,
    deps: [
      LoyaltyEngine.Identity,
      LoyaltyEngine.Imports,
      LoyaltyEngine.Ledger,
      LoyaltyEngine.Members,
      LoyaltyEngine.Partners,
      LoyaltyEngine.Webhooks
    ],
    exports: []
end
