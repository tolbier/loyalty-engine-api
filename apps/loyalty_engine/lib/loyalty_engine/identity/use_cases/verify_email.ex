defmodule LoyaltyEngine.Identity.UseCases.VerifyEmail do
  @moduledoc """
  Use case that redeems the token of an email verification link, valid once
  for the configured time (D70), and links its user to the member enrolled with that email,
  if any (D67). Members, wallets, and the ledger are not merged: the user is
  linked to each member, and a member may be linked to several users.
  """

  alias LoyaltyEngine.Identity.Ports.EmailVerifier
  alias LoyaltyEngine.Identity.UseCases.LinkMember
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken
  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Repo

  @doc "Verifies an email with the token of its link and returns the user, with their links."
  @spec call(term()) :: {:ok, User.t()} | {:error, :invalid_link}
  def call(token) when is_binary(token) do
    Repo.transact(fn ->
      with {:ok, user, email} <-
             email_verifier().redeem_email_verification(UserToken.hash(token), valid_since()) do
        {:ok, LinkMember.call(user, email)}
      end
    end)
    |> case do
      {:ok, user} -> {:ok, user}
      {:error, :not_found} -> {:error, :invalid_link}
    end
  end

  def call(_token), do: {:error, :invalid_link}

  @doc "The earliest issue time of a valid verification link."
  @spec valid_since() :: DateTime.t()
  def valid_since,
    do:
      DateTime.add(
        DateTime.utc_now(),
        -Config.fetch!(LoyaltyEngine.Identity, :email_verification_validity_s)
      )

  @spec email_verifier() :: EmailVerifier.t()
  defp email_verifier, do: Config.fetch!(LoyaltyEngine.Identity, :email_verifier)
end
