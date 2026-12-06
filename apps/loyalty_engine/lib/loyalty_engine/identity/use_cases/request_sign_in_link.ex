defmodule LoyaltyEngine.Identity.UseCases.RequestSignInLink do
  @moduledoc """
  Use case that emails a sign-in link (D42). For a known email it stores the
  hash of a new token and sends the link, the configured `sign_in_url` with
  the token in its fragment, so the token never reaches a server log or a
  `Referer` header. The answer is `:ok` whether the email is known or not, and
  a failed delivery is only logged, so the answer reveals nothing.
  """

  require Logger

  alias LoyaltyEngine.Identity.Ports.SignInLinkIssuer
  alias LoyaltyEngine.Identity.Ports.SignInLinkSender
  alias LoyaltyEngine.Identity.UserToken
  alias LoyaltyEngine.Infrastructure.Config

  @doc "Emails a sign-in link to the user with this email, if there is one."
  @spec call(term()) :: :ok | {:error, {:invalid, %{email: :required}}}
  def call(email) do
    with {:ok, email} <- present(email) do
      case sign_in_link_issuer().fetch_user_by_email(email) do
        {:ok, user} -> send_link(user)
        {:error, :not_found} -> :ok
      end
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

  @spec sign_in_link_sender() :: SignInLinkSender.t()
  defp sign_in_link_sender, do: config(:sign_in_link_sender)

  defp config(key), do: Config.fetch!(LoyaltyEngine.Identity, key)
end
