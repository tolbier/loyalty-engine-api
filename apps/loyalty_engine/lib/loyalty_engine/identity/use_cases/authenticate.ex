defmodule LoyaltyEngine.Identity.UseCases.Authenticate do
  @moduledoc """
  Use case that finds the user of a session or a personal token (D42). A
  session lasts the configured time (D70), 60 days by default; a personal
  token lasts until it expires or is revoked (step 11.4).
  """

  alias LoyaltyEngine.Identity.Ports.TokenVerifier
  alias LoyaltyEngine.Identity.UseCases.SignIn
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken
  alias LoyaltyEngine.Infrastructure.Config

  @typedoc "The kind of a token that authenticates requests."
  @type kind :: :session | :personal

  @doc "Finds the user of a token of a kind."
  @spec call(kind(), term()) :: {:ok, User.t()} | {:error, :unauthenticated}
  def call(kind, token) when kind in [:session, :personal] and is_binary(token) do
    case fetch_user(kind, UserToken.hash(token)) do
      {:ok, user} -> {:ok, user}
      {:error, :not_found} -> {:error, :unauthenticated}
    end
  end

  def call(_kind, _token), do: {:error, :unauthenticated}

  defp fetch_user(:session, hash),
    do: token_verifier().fetch_session_user(hash, SignIn.session_valid_since())

  defp fetch_user(:personal, hash),
    do: token_verifier().fetch_personal_user(hash, DateTime.utc_now())

  @spec token_verifier() :: TokenVerifier.t()
  defp token_verifier, do: Config.fetch!(LoyaltyEngine.Identity, :token_verifier)
end
