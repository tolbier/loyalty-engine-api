defmodule LoyaltyEngine.Identity.UseCases.Authenticate do
  @moduledoc """
  Use case that finds the user of a session or a personal token (D42). A
  session lasts 60 days; a personal token lasts until it is revoked.
  """

  alias LoyaltyEngine.Identity.Ports.PersonalTokenStorer
  alias LoyaltyEngine.Identity.Ports.SessionStorer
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
    do: session_storer().fetch_user(hash, SignIn.session_valid_since())

  defp fetch_user(:personal, hash), do: personal_token_storer().fetch_user(hash)

  @spec session_storer() :: SessionStorer.t()
  defp session_storer, do: Config.fetch!(LoyaltyEngine.Identity, :session_storer)

  @spec personal_token_storer() :: PersonalTokenStorer.t()
  defp personal_token_storer, do: Config.fetch!(LoyaltyEngine.Identity, :personal_token_storer)
end
