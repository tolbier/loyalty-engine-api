defmodule LoyaltyEngine.Webhooks.UseCases.ManageEndpoint do
  @moduledoc """
  Use case that reads, sets, and rotates the secret of a partner's webhook
  endpoint (D62). A new endpoint and a rotation generate a secret, which the
  endpoint returned carries, to show once; an update keeps it. A partner
  without one gets one at the demo receiver, enabled, the first time it is
  read, so the demo notifies with no setup (step 8.5).
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.PublicId
  alias LoyaltyEngine.Webhooks.Endpoint
  alias LoyaltyEngine.Webhooks.Ports.EndpointRegistrar

  @typedoc "The attributes a partner sets, or `demo_receiver: true` for the demo receiver's URL."
  @type attrs :: %{
          optional(:url) => term(),
          optional(:enabled) => term(),
          optional(:demo_receiver) => term()
        }

  @doc "The partner's endpoint, with its secret, created at the demo receiver when it has none."
  @spec fetch(term()) :: {:ok, Endpoint.t()} | {:error, :partner_not_found}
  def fetch(partner_id) do
    with {:ok, partner_uuid} <- partner(partner_id) do
      case endpoint_registrar().fetch_endpoint(partner_uuid) do
        {:ok, endpoint} -> {:ok, endpoint}
        {:error, :not_found} -> create_at_demo_receiver(partner_uuid)
      end
    end
  end

  # An unknown partner fails the endpoint's foreign key.
  defp create_at_demo_receiver(partner_id) do
    case put(partner_id, %{demo_receiver: true}) do
      {:ok, endpoint, _outcome} -> {:ok, endpoint}
      {:error, _changeset} -> {:error, :partner_not_found}
    end
  end

  @doc "Creates or updates the partner's endpoint."
  @spec put(term(), attrs()) ::
          {:ok, Endpoint.t(), EndpointRegistrar.outcome()}
          | {:error, :partner_not_found | Ecto.Changeset.t()}
  def put(partner_id, attrs) do
    with {:ok, partner_uuid} <- partner(partner_id) do
      attrs = with_demo_receiver(partner_uuid, attrs)
      endpoint_registrar().put_endpoint(partner_uuid, attrs, Endpoint.generate_secret())
    end
  end

  @doc "Replaces the secret of the partner's endpoint."
  @spec rotate_secret(Ecto.UUID.t()) :: {:ok, Endpoint.t()} | {:error, :partner_not_found}
  def rotate_secret(partner_id) do
    with {:ok, _endpoint} <- fetch(partner_id) do
      {:ok, _endpoint} =
        endpoint_registrar().rotate_secret(partner_id, Endpoint.generate_secret())
    end
  end

  @doc "The demo receiver's URL for the partner."
  @spec demo_receiver_url(Ecto.UUID.t()) :: String.t()
  def demo_receiver_url(partner_id) do
    LoyaltyEngine.Webhooks
    |> Config.fetch!(:demo_receiver_url)
    |> String.replace("{partner_id}", partner_id)
  end

  @doc "Whether the endpoint is the demo receiver."
  @spec demo_receiver?(Endpoint.t()) :: boolean()
  def demo_receiver?(endpoint), do: endpoint.url == demo_receiver_url(endpoint.partner_id)

  # `demo_receiver: true` stands for the demo receiver's URL; any other value
  # leaves the URL to the attributes.
  defp with_demo_receiver(partner_id, attrs) do
    case Map.pop(attrs, :demo_receiver) do
      {true, attrs} -> Map.put(attrs, :url, demo_receiver_url(partner_id))
      {_other, attrs} -> attrs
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
