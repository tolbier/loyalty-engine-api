defmodule LoyaltyEngine.Identity.UseCases.SignIn do
  @moduledoc """
  Use case that exchanges the token of a sign-in link for a session (D42). In
  one transaction it redeems the link token, valid once for 15 minutes, or
  an invitation's, valid once for 7 days (D51), and
  stores a new session token, valid for 60 days, whose secret only the caller
  receives. Signing out deletes the session.
  """

  alias LoyaltyEngine.Identity.Ports.SessionStorer
  alias LoyaltyEngine.Identity.Ports.SignInLinkStorer
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken
  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Repo

  @link_validity_s 15 * 60
  @invitation_validity_s 7 * 24 * 60 * 60
  @session_validity_s 60 * 24 * 60 * 60

  @typedoc "A signed-in user and the secret of their new session."
  @type signed_in :: %{user: User.t(), session_token: String.t()}

  @doc "Signs in with the token of a sign-in link."
  @spec call(term()) :: {:ok, signed_in()} | {:error, :invalid_link}
  def call(token) when is_binary(token) do
    Repo.transact(fn ->
      with {:ok, user} <- redeem(UserToken.hash(token)) do
        {secret, hash} = UserToken.generate()
        :ok = session_storer().insert(user, hash)
        {:ok, %{user: user, session_token: secret}}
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
  def sign_out(session_token), do: session_storer().delete(UserToken.hash(session_token))

  @doc "The earliest issue time of a valid session."
  @spec session_valid_since() :: DateTime.t()
  def session_valid_since, do: since(@session_validity_s)

  @doc "How long a session lasts, in seconds, for the cookie that carries it."
  @spec session_validity_s() :: pos_integer()
  def session_validity_s, do: @session_validity_s

  defp redeem(hash) do
    with {:error, :not_found} <- sign_in_link_storer().redeem(hash, since(@link_validity_s)),
         do: sign_in_link_storer().redeem_invitation(hash, since(@invitation_validity_s))
  end

  defp since(seconds), do: DateTime.add(DateTime.utc_now(), -seconds)

  @spec sign_in_link_storer() :: SignInLinkStorer.t()
  defp sign_in_link_storer, do: Config.fetch!(LoyaltyEngine.Identity, :sign_in_link_storer)

  @spec session_storer() :: SessionStorer.t()
  defp session_storer, do: Config.fetch!(LoyaltyEngine.Identity, :session_storer)
end
