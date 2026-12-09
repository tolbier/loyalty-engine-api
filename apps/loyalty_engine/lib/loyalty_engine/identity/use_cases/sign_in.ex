defmodule LoyaltyEngine.Identity.UseCases.SignIn do
  @moduledoc """
  Use case that exchanges the token of a sign-in link for a session (D42). In
  one transaction it redeems the link token, valid once for 15 minutes, or
  an invitation's, valid once for 7 days (D51), or uses an operator's demo
  link, valid any number of times while demo links are enabled (D65), and
  stores a new session token, valid for 60 days, whose secret only the caller
  receives. In the same transaction it links the user to the member of their
  email, if any, which gives them the member role (D67). Signing out deletes
  the session.
  """

  alias LoyaltyEngine.Identity.Ports.DemoLinkManager
  alias LoyaltyEngine.Identity.Ports.MemberLookup
  alias LoyaltyEngine.Identity.Ports.SessionStarter
  alias LoyaltyEngine.Identity.UseCases.ManageDemoLinks
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken
  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Repo

  @link_validity_s 15 * 60
  @invitation_validity_s 7 * 24 * 60 * 60
  @session_validity_s 60 * 24 * 60 * 60

  @typedoc "How the user signed in: an emailed link, an invitation, or a demo link."
  @type via :: :link | :invitation | :demo_link

  @typedoc "A signed-in user, the secret of their new session, and how they signed in."
  @type signed_in :: %{user: User.t(), session_token: String.t(), via: via()}

  @doc "Signs in with the token of a sign-in link."
  @spec call(term()) :: {:ok, signed_in()} | {:error, :invalid_link}
  def call(token) when is_binary(token) do
    Repo.transact(fn ->
      with {:ok, user, via} <- redeem(UserToken.hash(token)) do
        user = link_member(user)
        {secret, hash} = UserToken.generate()
        :ok = session_starter().insert_session(user, hash)
        {:ok, %{user: user, session_token: secret, via: via}}
      end
    end)
    |> case do
      {:ok, signed_in} -> {:ok, signed_in}
      {:error, :not_found} -> {:error, :invalid_link}
    end
  end

  def call(_token), do: {:error, :invalid_link}

  @doc "Deletes the session of a session token."
  @spec sign_out(String.t()) :: :ok
  def sign_out(session_token),
    do: session_starter().delete_session(UserToken.hash(session_token))

  @doc "The earliest issue time of a valid session."
  @spec session_valid_since() :: DateTime.t()
  def session_valid_since, do: since(@session_validity_s)

  @doc "How long a session lasts, in seconds, for the cookie that carries it."
  @spec session_validity_s() :: pos_integer()
  def session_validity_s, do: @session_validity_s

  defp redeem(hash) do
    with {:error, :not_found} <-
           tagged(session_starter().redeem_link(hash, since(@link_validity_s)), :link),
         {:error, :not_found} <-
           tagged(
             session_starter().redeem_invitation(hash, since(@invitation_validity_s)),
             :invitation
           ),
         do: demo_user(hash)
  end

  defp demo_user(hash) do
    if ManageDemoLinks.enabled?(),
      do: tagged(demo_link_manager().fetch_demo_user(hash), :demo_link),
      else: {:error, :not_found}
  end

  defp link_member(%User{email: email} = user) do
    case member_lookup().fetch_member_by_email(email) do
      {:ok, member} -> session_starter().link_member(user, member.id)
      {:error, :not_found} -> user
    end
  end

  defp tagged({:ok, user}, via), do: {:ok, user, via}
  defp tagged({:error, :not_found}, _via), do: {:error, :not_found}

  defp since(seconds), do: DateTime.add(DateTime.utc_now(), -seconds)

  @spec session_starter() :: SessionStarter.t()
  defp session_starter, do: Config.fetch!(LoyaltyEngine.Identity, :session_starter)

  @spec member_lookup() :: MemberLookup.t()
  defp member_lookup, do: Config.fetch!(LoyaltyEngine.Identity, :member_lookup)

  @spec demo_link_manager() :: DemoLinkManager.t()
  defp demo_link_manager, do: Config.fetch!(LoyaltyEngine.Identity, :demo_link_manager)
end
