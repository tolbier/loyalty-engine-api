defmodule LoyaltyEngine.Webhooks.Ports.EndpointRegistrar do
  @moduledoc "Outbound port of `ManageEndpoint`: it stores a partner's webhook endpoint (D62)."

  alias LoyaltyEngine.Webhooks.Endpoint

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "The partner's endpoint, or `{:error, :not_found}`."
  @callback fetch_endpoint(Ecto.UUID.t()) :: {:ok, Endpoint.t()} | {:error, :not_found}

  @doc "Creates the partner's endpoint with the attributes and the secret."
  @callback create_endpoint(Ecto.UUID.t(), Endpoint.attrs(), secret :: String.t()) ::
              {:ok, Endpoint.t()} | {:error, Ecto.Changeset.t()}

  @doc """
  Updates the URL of the partner's endpoint and whether it is enabled,
  keeping its secret; the changeset when the attributes are invalid.
  """
  @callback update_endpoint(Ecto.UUID.t(), Endpoint.attrs()) ::
              {:ok, Endpoint.t()} | {:error, :not_found | Ecto.Changeset.t()}

  @doc "Replaces the secret of the partner's endpoint, or `{:error, :not_found}`."
  @callback rotate_secret(Ecto.UUID.t(), secret :: String.t()) ::
              {:ok, Endpoint.t()} | {:error, :not_found}
end
