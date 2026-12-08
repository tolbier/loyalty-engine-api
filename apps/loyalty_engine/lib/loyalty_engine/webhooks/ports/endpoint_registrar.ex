defmodule LoyaltyEngine.Webhooks.Ports.EndpointRegistrar do
  @moduledoc "Outbound port of `SetEndpoint`: it stores a partner's webhook endpoint (D62)."

  alias LoyaltyEngine.Webhooks.Endpoint

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Creates or replaces the partner's endpoint with the URL and the secret, and
  enables it. Returns the changeset when the URL is invalid.
  """
  @callback put_endpoint(Ecto.UUID.t(), url :: term(), secret :: String.t()) ::
              {:ok, Endpoint.t()} | {:error, Ecto.Changeset.t()}
end
