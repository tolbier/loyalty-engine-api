defmodule LoyaltyEngine.Identity.Ports.ApiKeyManager do
  @moduledoc """
  Outbound port of the client that manages a partner's API keys: it stores,
  lists, and revokes them (D47).
  """

  alias LoyaltyEngine.Identity.ApiKey

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Stores a valid new key changeset."
  @callback insert(Ecto.Changeset.t()) :: {:ok, ApiKey.t()}

  @doc "Lists a partner's keys, revoked ones included, oldest first."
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
end
