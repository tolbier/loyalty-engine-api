defmodule LoyaltyEngineApi.WebhookEndpoint.JSON do
  @moduledoc """
  Renders a partner's webhook endpoint as a JSON:API `webhookEndpoints`
  resource (D62), whose id is the partner's, since a partner has one. Its
  secret is rendered only when it is created or rotated. `demoReceiver`
  tells whether it is the demo receiver, every partner's default (step 8.5),
  and `demoFailureRate` which percentage of the deliveries it fails (step
  8.25).
  """

  alias LoyaltyEngine.Webhooks
  alias LoyaltyEngine.Webhooks.Endpoint

  @doc "A document with the endpoint, without its secret."
  @spec show(Endpoint.t()) :: map()
  def show(endpoint), do: %{data: resource(endpoint)}

  @doc "A document with the endpoint and its secret, shown only now."
  @spec with_secret(Endpoint.t()) :: map()
  def with_secret(endpoint),
    do: %{data: update_in(resource(endpoint).attributes, &Map.put(&1, :secret, endpoint.secret))}

  defp resource(endpoint) do
    %{
      type: "webhookEndpoints",
      id: endpoint.partner_id,
      attributes: %{
        url: endpoint.url,
        enabled: endpoint.enabled,
        demoReceiver: Webhooks.demo_receiver?(endpoint),
        demoFailureRate: Webhooks.demo_failure_rate(endpoint),
        insertedAt: endpoint.inserted_at,
        updatedAt: endpoint.updated_at
      }
    }
  end
end
