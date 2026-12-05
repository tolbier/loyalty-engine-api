defmodule LoyaltyEngine.Identity.Adapters.Ecto.SessionStoreTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  alias LoyaltyEngine.Identity.Adapters.Ecto.PersonalTokenStore
  alias LoyaltyEngine.Identity.Adapters.Ecto.SessionStore
  alias LoyaltyEngine.Identity.Adapters.Ecto.UserStore
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken

  setup do
    {:ok, user} = UserStore.register(User.registration_changeset(%{email: "ada@example.com"}))
    {:ok, user: user}
  end

  defp ago(seconds), do: DateTime.add(DateTime.utc_now(), -seconds)

  test "[RM_7_5] finds the user of a session until it expires or is deleted", %{user: user} do
    session = :crypto.strong_rand_bytes(32)
    :ok = SessionStore.insert(user, session)

    assert SessionStore.fetch_user(session, ago(60)) == {:ok, user}
    assert SessionStore.fetch_user(session, ago(60)) == {:ok, user}

    Repo.query!(
      "UPDATE users_tokens SET inserted_at = now() - interval '61 seconds' WHERE token_hash = $1",
      [session]
    )

    assert SessionStore.fetch_user(session, ago(60)) == {:error, :not_found}

    assert SessionStore.delete(session) == :ok
    assert Repo.aggregate(UserToken, :count) == 0
  end

  test "[RM_7_5] neither finds nor deletes a personal token", %{user: user} do
    personal = :crypto.strong_rand_bytes(32)
    {:ok, _token} = PersonalTokenStore.insert(user, personal, "CLI")

    assert SessionStore.fetch_user(personal, ago(60)) == {:error, :not_found}
    assert SessionStore.delete(personal) == :ok
    assert Repo.aggregate(UserToken, :count) == 1
  end
end
