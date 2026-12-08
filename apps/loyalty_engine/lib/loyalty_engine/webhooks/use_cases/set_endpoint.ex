defmodule LoyaltyEngine.Webhooks.UseCases.SetEndpoint do
  @moduledoc """
  Use case that sets a partner's webhook endpoint with a new secret, so
  setting it again also rotates the secret (D62).
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.PublicId
  alias LoyaltyEngine.Webhooks.Endpoint
  alias LoyaltyEngine.Webhooks.Ports.EndpointRegistrar

  @doc "Sets the endpoint; its `secret` is shown once, to the caller."
  @spec call(term(), term()) ::
          {:ok, Endpoint.t()} | {:error, :partner_not_found | Ecto.Changeset.t()}
  def call(partner_id, url) do
    with {:ok, partner_uuid} <- partner(partner_id) do
      endpoint_registrar().put_endpoint(partner_uuid, url, Endpoint.generate_secret())
    end
  end

  defp partner(partner_id) do
    case PublicId.cast(partner_id) do
      {:ok, uuid} -> {:ok, uuid}
      {:error, :not_found} -> {:error, :partner_not_found}
    end
  end

  @spec endpoint_registrar() :: EndpointRegistrar.t()
  defp endpoint_registrar, do: Config.fetch!(LoyaltyEngine.Webhooks, :endpoint_registrar)
end
