defmodule LoyaltyEngine.Identity do
  @moduledoc """
  Public facade of the identity context, which owns the users, their sign-in
  links, sessions, and personal tokens (D42). People sign in with magic links:
  a user asks for a link by email, and the token of that link becomes a
  session. Tools authenticate with personal tokens. Only hashes of the tokens
  are stored.
  """

  use Boundary, deps: [LoyaltyEngine.Infrastructure], exports: [User, UserToken]

  alias LoyaltyEngine.Identity.UseCases.Authenticate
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
end
