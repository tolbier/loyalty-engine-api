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
  @spec put_endpoint(Ecto.UUID.t(), Endpoint.attrs(), String.t()) ::
          {:ok, Endpoint.t(), :created | :updated} | {:error, Ecto.Changeset.t()}
  def put_endpoint(partner_id, attrs, secret) do
    case fetch_endpoint(partner_id) do
      {:ok, endpoint} ->
        endpoint |> Endpoint.update_changeset(attrs) |> Repo.update() |> tag(:updated)

      {:error, :not_found} ->
        partner_id |> Endpoint.create_changeset(secret, attrs) |> Repo.insert() |> tag(:created)
    end
  end

  @impl true
  @spec rotate_secret(Ecto.UUID.t(), String.t()) :: {:ok, Endpoint.t()} | {:error, :not_found}
  def rotate_secret(partner_id, secret) do
    with {:ok, endpoint} <- fetch_endpoint(partner_id) do
      {:ok, Repo.update!(Ecto.Changeset.change(endpoint, secret: secret))}
    end
  end

  defp tag({:ok, endpoint}, outcome), do: {:ok, endpoint, outcome}
  defp tag({:error, changeset}, _outcome), do: {:error, changeset}
end
