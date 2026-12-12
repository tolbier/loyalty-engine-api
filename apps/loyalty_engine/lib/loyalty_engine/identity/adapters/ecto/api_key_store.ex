defmodule LoyaltyEngine.Identity.Adapters.Ecto.ApiKeyStore do
  @moduledoc """
  Ecto store of API keys, which implements the `ApiKeyManager` and
  `ApiKeyVerifier` ports (D47). A partner lists, revokes, archives, and
  limits to address ranges only its own keys, and only active ones are limited; an archived key is in none of its lists, and a revoked key is
  never found as active.
  """

  @behaviour LoyaltyEngine.Identity.Ports.ApiKeyManager
  @behaviour LoyaltyEngine.Identity.Ports.ApiKeyVerifier

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Identity.ApiKey
  alias LoyaltyEngine.Infrastructure.Repo

  @impl true
  @spec insert(Ecto.Changeset.t()) :: {:ok, ApiKey.t()}
  def insert(changeset), do: Repo.insert(changeset)

  @impl true
  @spec list(Ecto.UUID.t()) :: [ApiKey.t()]
  def list(partner_id), do: Repo.all(from k in of_partner(partner_id), order_by: k.id)

  @impl true
  @spec archive(Ecto.UUID.t(), Ecto.UUID.t(), DateTime.t()) ::
          {:ok, ApiKey.t()} | {:error, :active | :not_found}
  def archive(partner_id, public_id, now) do
    query =
      from k in of_partner(partner_id),
        where: k.public_id == ^public_id and not is_nil(k.revoked_at),
        select: k,
        update: [set: [archived_at: ^now]]

    case Repo.update_all(query, []) do
      {1, [api_key]} -> {:ok, api_key}
      {0, []} -> not_archived(partner_id, public_id)
    end
  end

  # Tells an active key, which must be revoked first, from one it cannot see.
  defp not_archived(partner_id, public_id) do
    if Repo.exists?(from k in of_partner(partner_id), where: k.public_id == ^public_id),
      do: {:error, :active},
      else: {:error, :not_found}
  end

  @impl true
  @spec update_allowed_ips(Ecto.UUID.t(), Ecto.UUID.t(), [String.t()]) ::
          {:ok, ApiKey.t()} | {:error, :revoked | :not_found}
  def update_allowed_ips(partner_id, public_id, allowed_ips) do
    query =
      from k in of_partner(partner_id),
        where: k.public_id == ^public_id and is_nil(k.revoked_at),
        select: k,
        update: [set: [allowed_ips: ^allowed_ips]]

    case Repo.update_all(query, []) do
      {1, [api_key]} -> {:ok, api_key}
      {0, []} -> not_updated(partner_id, public_id)
    end
  end

  # Tells a revoked key, whose ranges no longer matter, from one it cannot see.
  defp not_updated(partner_id, public_id) do
    if Repo.exists?(from k in of_partner(partner_id), where: k.public_id == ^public_id),
      do: {:error, :revoked},
      else: {:error, :not_found}
  end

  @impl true
  @spec revoke(Ecto.UUID.t(), Ecto.UUID.t(), DateTime.t(), Ecto.UUID.t()) ::
          {:ok, ApiKey.t()} | {:error, :not_found}
  def revoke(partner_id, public_id, now, revoked_by_user_id) do
    query =
      from k in of_partner(partner_id),
        where: k.public_id == ^public_id,
        select: k,
        update: [
          set: [
            revoked_at: fragment("coalesce(?, ?)", k.revoked_at, ^now),
            revoked_by_user_id:
              fragment(
                "CASE WHEN ? IS NULL THEN ? ELSE ? END",
                k.revoked_at,
                type(^revoked_by_user_id, Ecto.UUID),
                k.revoked_by_user_id
              )
          ]
        ]

    case Repo.update_all(query, []) do
      {1, [api_key]} -> {:ok, api_key}
      {0, []} -> {:error, :not_found}
    end
  end

  @impl true
  @spec fetch_active(String.t()) :: {:ok, ApiKey.t()} | {:error, :not_found}
  def fetch_active(lookup_id) do
    case Repo.one(from k in ApiKey, where: k.lookup_id == ^lookup_id and is_nil(k.revoked_at)) do
      %ApiKey{} = api_key -> {:ok, api_key}
      nil -> {:error, :not_found}
    end
  end

  @impl true
  @spec touch(ApiKey.t(), DateTime.t()) :: :ok
  def touch(%ApiKey{id: id}, now) do
    Repo.update_all(from(k in ApiKey, where: k.id == ^id), set: [last_used_at: now])
    :ok
  end

  # A partner's keys, but not those it archived, which it never sees again.
  defp of_partner(partner_id),
    do: from(k in ApiKey, where: k.partner_id == ^partner_id and is_nil(k.archived_at))
end
