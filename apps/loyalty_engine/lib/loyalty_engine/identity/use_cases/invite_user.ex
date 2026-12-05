defmodule LoyaltyEngine.Identity.UseCases.InviteUser do
  @moduledoc """
  Use case that emails a new partner user their invitation (D51): it stores
  the hash of a new invitation token, valid once for 7 days, and sends the
  link, the configured `sign_in_url` with the token in its fragment, as a
  sign-in link does. A failed delivery is only logged: the user can still ask
  for a sign-in link.
  """

  require Logger

  alias LoyaltyEngine.Identity.Ports.SignInLinkSender
  alias LoyaltyEngine.Identity.Ports.SignInLinkStorer
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken
  alias LoyaltyEngine.Infrastructure.Config

  @doc "Invites the user to sign in for the named partner."
  @spec call(User.t(), String.t()) :: :ok
  def call(user, partner_name) do
    {secret, hash} = UserToken.generate()
    :ok = sign_in_link_storer().insert_invitation(user, hash)
    link = config(:sign_in_url) <> "#token=" <> secret

    case sign_in_link_sender().deliver_invitation(user.email, link, partner_name) do
      :ok ->
        :ok

      {:error, reason} ->
        Logger.error("could not send an invitation: #{inspect(reason)}")
        :ok
    end
  end

  @spec sign_in_link_storer() :: SignInLinkStorer.t()
  defp sign_in_link_storer, do: config(:sign_in_link_storer)

  @spec sign_in_link_sender() :: SignInLinkSender.t()
  defp sign_in_link_sender, do: config(:sign_in_link_sender)

  defp config(key), do: Config.fetch!(LoyaltyEngine.Identity, key)
end
