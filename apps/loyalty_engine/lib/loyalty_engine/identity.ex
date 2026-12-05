defmodule LoyaltyEngine.Identity do
  @moduledoc """
  Public facade of the identity context, which owns the users, their sign-in
  links, sessions, and personal tokens, and the partners' API keys (D42,
  D47). People sign in with magic links: a user asks for a link by email, and
  the token of that link becomes a session. Tools authenticate with personal
  tokens, and partner systems with their partner's API keys. Only hashes of
  the secrets are stored.
  """

  use Boundary, deps: [LoyaltyEngine.Infrastructure], exports: [ApiKey, User, UserToken]

  alias LoyaltyEngine.Identity.ApiKey
  alias LoyaltyEngine.Identity.UseCases.Authenticate
  alias LoyaltyEngine.Identity.UseCases.AuthenticateApiKey
  alias LoyaltyEngine.Identity.UseCases.InviteUser
  alias LoyaltyEngine.Identity.UseCases.ManageApiKeys
  alias LoyaltyEngine.Identity.UseCases.ManagePersonalTokens
  alias LoyaltyEngine.Identity.UseCases.RegisterUser
  alias LoyaltyEngine.Identity.UseCases.RequestSignInLink
  alias LoyaltyEngine.Identity.UseCases.SignIn
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken

  @doc """
  Registers a user from an `:email`, an optional `:operator` flag, and an
  optional `:partner_id`, the public id of the partner whose staff the user
  is. Users are created by an operator's task, not by signing up (D42).
  Returns `{:error, :partner_not_found}` for a partner that does not exist.
  """
  @spec register_user(term()) :: {:ok, User.t()} | {:error, RegisterUser.error()}
  defdelegate register_user(attrs), to: RegisterUser, as: :call

  @doc """
  Emails a new user an invitation to sign in for the named partner, with a
  link valid once for 7 days (D51). A failed delivery is only logged.
  """
  @spec invite_user(User.t(), String.t()) :: :ok
  defdelegate invite_user(user, partner_name), to: InviteUser, as: :call

  @doc "The roles of a user (D42)."
  @spec roles(User.t()) :: [User.role()]
  defdelegate roles(user), to: User

  @doc """
  Emails a sign-in link to the user with this email, without regard to case.
  It returns `:ok` whether the user exists or not, and when the email cannot
  be sent, so the answer never reveals who has an account.
  """
  @spec request_sign_in_link(term()) :: :ok | {:error, {:invalid, %{email: :required}}}
  defdelegate request_sign_in_link(email), to: RequestSignInLink, as: :call

  @doc """
  Exchanges the token of a sign-in link, valid once for 15 minutes, for a
  session token valid for 60 days.
  """
  @spec sign_in(term()) :: {:ok, SignIn.signed_in()} | {:error, :invalid_link}
  defdelegate sign_in(token), to: SignIn, as: :call

  @doc "Finds the user of a session or personal token."
  @spec authenticate(Authenticate.kind(), term()) :: {:ok, User.t()} | {:error, :unauthenticated}
  defdelegate authenticate(kind, token), to: Authenticate, as: :call

  @doc "How long a session lasts, in seconds."
  @spec session_validity_s() :: pos_integer()
  defdelegate session_validity_s(), to: SignIn

  @doc "Ends the session of a session token."
  @spec sign_out(String.t()) :: :ok
  defdelegate sign_out(session_token), to: SignIn, as: :sign_out

  @doc """
  Creates a personal token with a `:name` for a user's tools. Its secret is
  returned only here.
  """
  @spec create_personal_token(User.t(), term()) ::
          {:ok, ManagePersonalTokens.created()} | {:error, {:invalid, UserToken.errors()}}
  defdelegate create_personal_token(user, attrs), to: ManagePersonalTokens, as: :create

  @doc "Lists a user's personal tokens, oldest first, without their secrets."
  @spec list_personal_tokens(User.t()) :: [UserToken.t()]
  defdelegate list_personal_tokens(user), to: ManagePersonalTokens, as: :list

  @doc "Revokes one of a user's personal tokens by public id."
  @spec revoke_personal_token(User.t(), term()) :: :ok | {:error, :not_found}
  defdelegate revoke_personal_token(user, public_id), to: ManagePersonalTokens, as: :revoke

  @doc """
  Creates an API key with a `:name` for the partner of a partner user. Its
  secret, `le_live_<id>_<secret>`, is returned only here. A user of no partner
  gets `{:error, :no_partner}`.
  """
  @spec create_api_key(User.t(), term()) ::
          {:ok, ManageApiKeys.created()} | {:error, {:invalid, ApiKey.errors()} | :no_partner}
  defdelegate create_api_key(user, attrs), to: ManageApiKeys, as: :create

  @doc "Lists the API keys of a partner user's partner, revoked ones included, oldest first."
  @spec list_api_keys(User.t()) :: {:ok, [ApiKey.t()]} | {:error, :no_partner}
  defdelegate list_api_keys(user), to: ManageApiKeys, as: :list

  @doc """
  Revokes an API key of a partner user's partner by public id. Revoking a
  revoked key keeps its first revocation.
  """
  @spec revoke_api_key(User.t(), term()) ::
          {:ok, ApiKey.t()} | {:error, :not_found | :no_partner}
  defdelegate revoke_api_key(user, public_id), to: ManageApiKeys, as: :revoke

  @doc "Whether a bearer token is an API key's secret, by its `le_live_` prefix."
  @spec api_key?(term()) :: boolean()
  defdelegate api_key?(token), to: ApiKey

  @doc """
  Finds the active API key of a secret and records its use. A revoked or
  unknown key returns `{:error, :unauthenticated}`.
  """
  @spec authenticate_api_key(term()) :: {:ok, ApiKey.t()} | {:error, :unauthenticated}
  defdelegate authenticate_api_key(secret), to: AuthenticateApiKey, as: :call
end
