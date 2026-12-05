defmodule LoyaltyEngine.Identity.UseCases.AuthenticateApiKey do
  @moduledoc """
  Use case that finds the active API key of a secret and records its use
  (D47). The lookup id in the secret finds the key, and the hash of the whole
  secret must match the stored one, compared in constant time.
  """

  alias LoyaltyEngine.Identity.ApiKey
  alias LoyaltyEngine.Identity.Ports.ApiKeyVerifier
  alias LoyaltyEngine.Infrastructure.Config

  @doc "Finds the active key of a secret, or returns `{:error, :unauthenticated}`."
  @spec call(term()) :: {:ok, ApiKey.t()} | {:error, :unauthenticated}
  def call(secret) do
    with {:ok, lookup_id} <- ApiKey.lookup_id(secret),
         {:ok, api_key} <- api_key_verifier().fetch_active(lookup_id),
         true <- ApiKey.matches?(api_key, secret) do
      now = DateTime.utc_now()
      :ok = api_key_verifier().touch(api_key, now)
      {:ok, %{api_key | last_used_at: now}}
    else
      _invalid -> {:error, :unauthenticated}
    end
  end

  @spec api_key_verifier() :: ApiKeyVerifier.t()
  defp api_key_verifier, do: Config.fetch!(LoyaltyEngine.Identity, :api_key_verifier)
end
