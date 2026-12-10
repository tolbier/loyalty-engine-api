defmodule LoyaltyEngine.Infrastructure do
  @moduledoc """
  Shared infrastructure of the domain: the Ecto repository, the configuration
  reader, the page of a collection, the cast of public ids, and the wait for an
  unavailable database. Capabilities use them; this boundary depends on no
  capability.
  """

  use Boundary,
    deps: [],
    exports: [Config, EncryptedBinary, Mailer, Outage, Page, PublicId, Repo, Transaction]
end
