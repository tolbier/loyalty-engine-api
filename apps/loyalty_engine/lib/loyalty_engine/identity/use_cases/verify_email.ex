defmodule LoyaltyEngine.Identity.UseCases.VerifyEmail do
  @moduledoc """
  Use case that redeems the token of an email verification link, valid once
  for 15 minutes, and links its user to the member enrolled with that email,
  if any (D67). Members, wallets, and the ledger are not merged: the user is
  linked to each member, and a member may be linked to several users.
  """

  alias LoyaltyEngine.Identity.Ports.EmailVerifier
  alias LoyaltyEngine.Identity.Ports.MemberLookup
  alias LoyaltyEngine.Identity.Ports.SessionStarter
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken
  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Repo

  @validity_s 15 * 60

  @doc "Verifies an email with the token of its link and returns the user, with their links."
  @spec call(term()) :: {:ok, User.t()} | {:error, :invalid_link}
  def call(token) when is_binary(token) do
    valid_since = DateTime.add(DateTime.utc_now(), -@validity_s)

    Repo.transact(fn ->
      with {:ok, user, email} <-
             email_verifier().redeem_email_verification(UserToken.hash(token), valid_since) do
        {:ok, link_member(user, email)}
      end
    end)
    |> case do
      {:ok, user} -> {:ok, user}
      {:error, :not_found} -> {:error, :invalid_link}
    end
  end

  def call(_token), do: {:error, :invalid_link}

  defp link_member(user, email) do
    case member_lookup().fetch_member_by_email(email) do
      {:ok, member} -> session_starter().link_member(user, member.id)
      {:error, :not_found} -> user
    end
  end

  @spec email_verifier() :: EmailVerifier.t()
  defp email_verifier, do: Config.fetch!(LoyaltyEngine.Identity, :email_verifier)

  @spec member_lookup() :: MemberLookup.t()
  defp member_lookup, do: Config.fetch!(LoyaltyEngine.Identity, :member_lookup)

  @spec session_starter() :: SessionStarter.t()
  defp session_starter, do: Config.fetch!(LoyaltyEngine.Identity, :session_starter)
end
