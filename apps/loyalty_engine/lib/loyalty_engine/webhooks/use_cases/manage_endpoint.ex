defmodule LoyaltyEngine.Webhooks.UseCases.ManageEndpoint do
  @moduledoc """
  Use case that reads, sets, and rotates the secret of a partner's webhook
  endpoint (D62). A new endpoint and a rotation generate a secret, which the
  endpoint returned carries, to show once; an update keeps it.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.PublicId
  alias LoyaltyEngine.Webhooks.Endpoint
  alias LoyaltyEngine.Webhooks.Ports.EndpointRegistrar

  @doc "The partner's endpoint, with its secret."
  @spec fetch(Ecto.UUID.t()) :: {:ok, Endpoint.t()} | {:error, :not_found}
  def fetch(partner_id), do: endpoint_registrar().fetch_endpoint(partner_id)

  @doc "Creates or updates the partner's endpoint."
  @spec put(term(), Endpoint.attrs()) ::
          {:ok, Endpoint.t(), EndpointRegistrar.outcome()}
          | {:error, :partner_not_found | Ecto.Changeset.t()}
  def put(partner_id, attrs) do
    with {:ok, partner_uuid} <- partner(partner_id) do
      endpoint_registrar().put_endpoint(partner_uuid, attrs, Endpoint.generate_secret())
    end
  end

  @doc "Replaces the secret of the partner's endpoint."
  @spec rotate_secret(Ecto.UUID.t()) :: {:ok, Endpoint.t()} | {:error, :not_found}
  def rotate_secret(partner_id),
    do: endpoint_registrar().rotate_secret(partner_id, Endpoint.generate_secret())

  defp partner(partner_id) do
    case PublicId.cast(partner_id) do
      {:ok, uuid} -> {:ok, uuid}
      {:error, :not_found} -> {:error, :partner_not_found}
    end
  end

  @spec endpoint_registrar() :: EndpointRegistrar.t()
  defp endpoint_registrar, do: Config.fetch!(LoyaltyEngine.Webhooks, :endpoint_registrar)
end
