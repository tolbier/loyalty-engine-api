defmodule LoyaltyEngine.Identity.Adapters.Ecto.SignInLinkStoreTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  alias LoyaltyEngine.Identity.Adapters.Ecto.SessionStore
  alias LoyaltyEngine.Identity.Adapters.Ecto.SignInLinkStore
  alias LoyaltyEngine.Identity.Adapters.Ecto.UserStore
  alias LoyaltyEngine.Identity.User

  setup do
    {:ok, user} = UserStore.register(User.registration_changeset(%{email: "ada@example.com"}))
    {:ok, user: user}
  end

  defp hash, do: :crypto.strong_rand_bytes(32)
  defp ago(seconds), do: DateTime.add(DateTime.utc_now(), -seconds)

  test "[RM_7_5] redeems a link token once, while it is valid", %{user: user} do
    token_hash = hash()
    :ok = SignInLinkStore.insert(user, token_hash)

    assert SignInLinkStore.redeem(token_hash, ago(900)) == {:ok, user}
    assert SignInLinkStore.redeem(token_hash, ago(900)) == {:error, :not_found}
  end

  test "[RM_7_5] does not redeem an expired token, nor a session", %{user: user} do
    expired = hash()
    session = hash()
    :ok = SignInLinkStore.insert(user, expired)
    :ok = SessionStore.insert(user, session)

    Repo.query!(
      "UPDATE users_tokens SET inserted_at = now() - interval '901 seconds' WHERE token_hash = $1",
      [expired]
    )

    assert SignInLinkStore.redeem(expired, ago(900)) == {:error, :not_found}
    assert SignInLinkStore.redeem(session, ago(900)) == {:error, :not_found}
  end

  test "[RM_7_13] redeems an invitation once within its validity, apart from sign-in links", %{
    user: user
  } do
    invitation = hash()
    :ok = SignInLinkStore.insert_invitation(user, invitation)

    assert SignInLinkStore.redeem(invitation, ago(900)) == {:error, :not_found}
    assert SignInLinkStore.redeem_invitation(invitation, ago(7 * 86_400)) == {:ok, user}
    assert SignInLinkStore.redeem_invitation(invitation, ago(7 * 86_400)) == {:error, :not_found}
  end

  test "[RM_7_13] does not redeem an expired invitation", %{user: user} do
    expired = hash()
    :ok = SignInLinkStore.insert_invitation(user, expired)

    Repo.query!(
      "UPDATE users_tokens SET inserted_at = now() - interval '8 days' WHERE token_hash = $1",
      [expired]
    )

    assert SignInLinkStore.redeem_invitation(expired, ago(7 * 86_400)) == {:error, :not_found}
  end
end
