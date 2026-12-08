defmodule LoyaltyEngine.Webhooks.Adapters.Ecto.EndpointStore do
  @moduledoc "Ecto adapter that stores the partners' webhook endpoints, one per partner (D62)."

  @behaviour LoyaltyEngine.Webhooks.Ports.EndpointRegistrar

  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Webhooks.Endpoint

  @impl true
  @spec fetch_endpoint(Ecto.UUID.t()) :: {:ok, Endpoint.t()} | {:error, :not_found}
  def fetch_endpoint(partner_id) do
    case Repo.get_by(Endpoint, partner_id: partner_id) do
      nil -> {:error, :not_found}
      endpoint -> {:ok, endpoint}
    end
  end

  @impl true
  @spec create_endpoint(Ecto.UUID.t(), Endpoint.attrs(), String.t()) ::
          {:ok, Endpoint.t()} | {:error, Ecto.Changeset.t()}
  def create_endpoint(partner_id, attrs, secret),
    do: partner_id |> Endpoint.create_changeset(secret, attrs) |> Repo.insert()

  @impl true
  @spec update_endpoint(Ecto.UUID.t(), Endpoint.attrs()) ::
          {:ok, Endpoint.t()} | {:error, :not_found | Ecto.Changeset.t()}
  def update_endpoint(partner_id, attrs) do
    with {:ok, endpoint} <- fetch_endpoint(partner_id) do
      endpoint |> Endpoint.update_changeset(attrs) |> Repo.update()
    end
  end

  @impl true
  @spec rotate_secret(Ecto.UUID.t(), String.t()) :: {:ok, Endpoint.t()} | {:error, :not_found}
  def rotate_secret(partner_id, secret) do
    with {:ok, endpoint} <- fetch_endpoint(partner_id) do
      {:ok, Repo.update!(Ecto.Changeset.change(endpoint, secret: secret))}
    end
  end
end
