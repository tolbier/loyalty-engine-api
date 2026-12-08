defmodule LoyaltyEngine.Webhooks.Adapters.Ecto.EndpointStore do
  @moduledoc "Ecto adapter that stores the partners' webhook endpoints, one per partner (D62)."

  @behaviour LoyaltyEngine.Webhooks.Ports.EndpointRegistrar

  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Webhooks.Endpoint

  @impl true
  @spec put_endpoint(Ecto.UUID.t(), term(), String.t()) ::
          {:ok, Endpoint.t()} | {:error, Ecto.Changeset.t()}
  def put_endpoint(partner_id, url, secret) do
    (Repo.get_by(Endpoint, partner_id: partner_id) || %Endpoint{})
    |> Endpoint.changeset(%{partner_id: partner_id, url: url, secret: secret, enabled: true})
    |> Repo.insert_or_update()
  end
end
