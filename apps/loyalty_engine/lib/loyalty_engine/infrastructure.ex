defmodule LoyaltyEngine.Infrastructure do
  @moduledoc """
  Shared infrastructure of the domain: the Ecto repository, the configuration
  reader, the page of a collection, and the cast of public ids. Capabilities
  use them; this boundary depends on no capability.
  """

  use Boundary,
    deps: [],
    exports: [Config, EncryptedBinary, Mailer, Page, PublicId, Repo, Transaction]
end
