defmodule LoyaltyEngine.Identity.UseCases.InviteUser do
  @moduledoc """
  Use case that emails a new partner user, or a new operator (D64), their
  invitation (D51): it stores
  the hash of a new invitation token, valid once for the configured time
  (D70), and sends the
  link, the configured `sign_in_url` with the token in its fragment, as a
  sign-in link does. A failed delivery is only logged: the user can still ask
  for a sign-in link.
  """

  require Logger

  alias LoyaltyEngine.Identity.Ports.InvitationIssuer
  alias LoyaltyEngine.Identity.Ports.SignInLinkSender
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken
  alias LoyaltyEngine.Infrastructure.Config

  @doc "Invites the user to sign in for the named partner."
  @spec call(User.t(), String.t()) :: :ok
  def call(user, partner_name),
    do: invite(user, &sign_in_link_sender().deliver_invitation(&1, &2, partner_name))

  @doc "Invites the user to sign in as an operator."
  @spec operator(User.t()) :: :ok
  def operator(user),
    do: invite(user, &sign_in_link_sender().deliver_operator_invitation(&1, &2))

  defp invite(user, deliver) do
    {secret, hash} = UserToken.generate()
    :ok = invitation_issuer().insert_invitation(user, hash)
    link = config(:sign_in_url) <> "#token=" <> secret

    case deliver.(user.email, link) do
      :ok ->
        :ok

      {:error, reason} ->
        Logger.error("could not send an invitation: #{inspect(reason)}")
        :ok
    end
  end

  @spec invitation_issuer() :: InvitationIssuer.t()
  defp invitation_issuer, do: config(:invitation_issuer)

  @spec sign_in_link_sender() :: SignInLinkSender.t()
  defp sign_in_link_sender, do: config(:sign_in_link_sender)

  defp config(key), do: Config.fetch!(LoyaltyEngine.Identity, key)
end
