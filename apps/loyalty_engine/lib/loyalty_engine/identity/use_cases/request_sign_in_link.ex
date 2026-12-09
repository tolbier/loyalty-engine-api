defmodule LoyaltyEngine.Identity.UseCases.RequestSignInLink do
  @moduledoc """
  Use case that emails a sign-in link (D42). For a known email it stores the
  hash of a new token and sends the link, the configured `sign_in_url` with
  the token in its fragment, so the token never reaches a server log or a
  `Referer` header. The answer is `:ok` whether the email is known or not, and
  a failed delivery is only logged, so the answer reveals nothing. A member
  without a user gets one, of no role until their sign-in links the member
  (D67).
  """

  require Logger

  alias LoyaltyEngine.Identity.Ports.MemberLookup
  alias LoyaltyEngine.Identity.Ports.SignInLinkIssuer
  alias LoyaltyEngine.Identity.Ports.SignInLinkSender
  alias LoyaltyEngine.Identity.Ports.UserRegistrar
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken
  alias LoyaltyEngine.Infrastructure.Config

  @doc "Emails a sign-in link to the user or member with this email, if there is one."
  @spec call(term()) :: :ok | {:error, {:invalid, %{email: :required}}}
  def call(email) do
    with {:ok, email} <- present(email) do
      case user_or_member(email) do
        {:ok, user} -> send_link(user)
        {:error, :not_found} -> :ok
      end
    end
  end

  defp user_or_member(email) do
    with {:error, :not_found} <- sign_in_link_issuer().fetch_user_by_email(email),
         {:ok, member} <- member_lookup().fetch_member_by_email(email),
         do: register_member_user(member.email)
  end

  # A concurrent request may register the same user first.
  defp register_member_user(email) do
    case user_registrar().register(User.registration_changeset(%{email: email})) do
      {:ok, user} -> {:ok, user}
      {:error, :email_taken} -> sign_in_link_issuer().fetch_user_by_email(email)
    end
  end

  defp present(email) when is_binary(email) do
    case String.trim(email) do
      "" -> invalid()
      email -> {:ok, email}
    end
  end

  defp present(_email), do: invalid()

  defp invalid, do: {:error, {:invalid, %{email: :required}}}

  defp send_link(user) do
    {secret, hash} = UserToken.generate()
    :ok = sign_in_link_issuer().insert_link(user, hash)

    case sign_in_link_sender().deliver(user.email, link(secret)) do
      :ok ->
        :ok

      {:error, reason} ->
        Logger.error("could not send a sign-in link: #{inspect(reason)}")
        :ok
    end
  end

  defp link(secret), do: config(:sign_in_url) <> "#token=" <> secret

  @spec sign_in_link_issuer() :: SignInLinkIssuer.t()
  defp sign_in_link_issuer, do: config(:sign_in_link_issuer)

  @spec member_lookup() :: MemberLookup.t()
  defp member_lookup, do: config(:member_lookup)

  @spec user_registrar() :: UserRegistrar.t()
  defp user_registrar, do: config(:user_registrar)

  @spec sign_in_link_sender() :: SignInLinkSender.t()
  defp sign_in_link_sender, do: config(:sign_in_link_sender)

  defp config(key), do: Config.fetch!(LoyaltyEngine.Identity, key)
end
