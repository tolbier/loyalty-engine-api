defmodule LoyaltyEngine.Bridges.PartnerWebhooks do
  @moduledoc """
  Implements the partners' `RegistrationNotifier` port with the webhooks'
  facade (D62): a registered partner gets its endpoint at the demo receiver,
  in the registration's transaction. The partners reach it only through the
  configuration, so `Partners` does not depend on `Webhooks`.
  """

  @behaviour LoyaltyEngine.Partners.Ports.RegistrationNotifier

  alias LoyaltyEngine.Partners.Partner
  alias LoyaltyEngine.Webhooks

  @impl true
  @spec notify(Partner.t()) :: :ok
  def notify(%Partner{public_id: partner_id}), do: Webhooks.create_endpoint(partner_id)
end
