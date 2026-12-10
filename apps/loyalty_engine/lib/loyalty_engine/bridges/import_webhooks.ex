defmodule LoyaltyEngine.Bridges.ImportWebhooks do
  @moduledoc """
  Implements the imports' `CompletionNotifier` port with the webhooks' facade
  (D68): an import that ends is recorded as an event for its partner's
  endpoint, in the transaction that completes it. The imports reach it only
  through the configuration, so `Imports` does not depend on `Webhooks`.
  """

  @behaviour LoyaltyEngine.Imports.Ports.CompletionNotifier

  alias LoyaltyEngine.Imports.Import
  alias LoyaltyEngine.Webhooks

  @impl true
  @spec notify(Import.t()) :: :ok
  def notify(%Import{} = import), do: Webhooks.record_import(import)
end
