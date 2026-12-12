defmodule LoyaltyEngineApi.ApiKeys.JSON do
  @moduledoc """
  Renders a partner's API keys as JSON:API `apiKeys` resources (D47), with
  their name, the `le_live_<id>` prefix that recognizes them, the address
  ranges they may be used from, and when they were created, last used, and
  revoked. A key's secret is rendered only when
  it is created.
  """

  use LoyaltyEngineApi, :verified_routes

  alias LoyaltyEngine.Identity.ApiKey

  @doc "A document with the partner's keys."
  @spec index([ApiKey.t()]) :: map()
  def index(api_keys), do: %{data: Enum.map(api_keys, &resource/1)}

  @doc "A document with one key."
  @spec show(ApiKey.t()) :: map()
  def show(api_key), do: %{data: resource(api_key)}

  @doc "A document with a new key and its secret, shown only now."
  @spec created(ApiKey.t(), String.t()) :: map()
  def created(api_key, secret),
    do: %{data: update_in(resource(api_key).attributes, &Map.put(&1, :key, secret))}

  @doc "The path of a key."
  @spec path(ApiKey.t()) :: String.t()
  def path(api_key), do: ~p"/api/v1/api-keys/#{api_key.public_id}"

  defp resource(api_key) do
    %{
      type: "apiKeys",
      id: api_key.public_id,
      attributes: %{
        name: api_key.name,
        prefix: "le_live_" <> api_key.lookup_id,
        allowedIps: api_key.allowed_ips,
        insertedAt: api_key.inserted_at,
        lastUsedAt: api_key.last_used_at,
        revokedAt: api_key.revoked_at
      },
      relationships: %{
        createdBy: %{data: user(api_key.created_by_user_id)},
        revokedBy: %{data: user(api_key.revoked_by_user_id)}
      }
    }
  end

  # Who created or revoked it (D52); none before step 7.17.
  defp user(nil), do: nil
  defp user(id), do: %{type: "users", id: id}
end
