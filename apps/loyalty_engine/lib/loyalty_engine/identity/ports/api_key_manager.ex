defmodule LoyaltyEngine.Identity.Ports.ApiKeyManager do
  @moduledoc """
  Outbound port of the client that manages a partner's API keys: it stores,
  lists, revokes, and archives them, and replaces their address ranges (D47).
  """

  alias LoyaltyEngine.Identity.ApiKey

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Stores a valid new key changeset."
  @callback insert(Ecto.Changeset.t()) :: {:ok, ApiKey.t()}

  @doc "Lists a partner's keys, revoked ones included and archived ones not, oldest first."
  @callback list(partner_id :: Ecto.UUID.t()) :: [ApiKey.t()]

  @doc """
  Revokes a partner's key by public id at the given time, by the user with
  the given public id, keeping the time and user of an earlier revocation.
  Returns `{:error, :not_found}` for a key of another partner or none.
  """
  @callback revoke(
              partner_id :: Ecto.UUID.t(),
              Ecto.UUID.t(),
              DateTime.t(),
              revoked_by_user_id :: Ecto.UUID.t()
            ) ::
              {:ok, ApiKey.t()} | {:error, :not_found}

  @doc """
  Replaces the address ranges of a partner's active key by public id with
  ranges already in canonical form. Returns `{:error, :revoked}` for a revoked
  key, and `{:error, :not_found}` for an archived key, a key of another
  partner, or none.
  """
  @callback update_allowed_ips(partner_id :: Ecto.UUID.t(), Ecto.UUID.t(), [String.t()]) ::
              {:ok, ApiKey.t()} | {:error, :revoked | :not_found}

  @doc """
  Archives a partner's revoked key by public id at the given time, so no list
  shows it again. Returns `{:error, :active}` for a key not yet revoked, and
  `{:error, :not_found}` for an archived key, a key of another partner, or
  none.
  """
  @callback archive(partner_id :: Ecto.UUID.t(), Ecto.UUID.t(), DateTime.t()) ::
              {:ok, ApiKey.t()} | {:error, :active | :not_found}
end
