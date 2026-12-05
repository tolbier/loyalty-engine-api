defmodule LoyaltyEngine.Identity.Ports.ApiKeyVerifier do
  @moduledoc """
  Outbound port of the client that authenticates requests with API keys: it
  finds an active key by its lookup id and records its use (D47).
  """

  alias LoyaltyEngine.Identity.ApiKey

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Returns the key with the lookup id that is not revoked."
  @callback fetch_active(lookup_id :: String.t()) :: {:ok, ApiKey.t()} | {:error, :not_found}

  @doc "Records the time a key was used."
  @callback touch(ApiKey.t(), DateTime.t()) :: :ok
end
