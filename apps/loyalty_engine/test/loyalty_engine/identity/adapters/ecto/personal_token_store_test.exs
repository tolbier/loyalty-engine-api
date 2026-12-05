defmodule LoyaltyEngine.Identity.Adapters.Ecto.PersonalTokenStoreTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  alias LoyaltyEngine.Identity.Adapters.Ecto.PersonalTokenStore
  alias LoyaltyEngine.Identity.Adapters.Ecto.SessionStore
  alias LoyaltyEngine.Identity.Adapters.Ecto.UserStore
  alias LoyaltyEngine.Identity.User

  defp register!(email) do
    {:ok, user} = UserStore.register(User.registration_changeset(%{email: email}))
    user
  end

  defp hash, do: :crypto.strong_rand_bytes(32)

  test "[RM_7_5] finds the user of a token whatever its age" do
    user = register!("ada@example.com")
    personal = hash()
    {:ok, _token} = PersonalTokenStore.insert(user, personal, "CLI")

    Repo.query!(
      "UPDATE users_tokens SET inserted_at = now() - interval '400 days' WHERE token_hash = $1",
      [personal]
    )

    assert PersonalTokenStore.fetch_user(personal) == {:ok, user}
  end

  test "[RM_7_5] does not find the user of a session" do
    user = register!("ada@example.com")
    session = hash()
    :ok = SessionStore.insert(user, session)

    assert PersonalTokenStore.fetch_user(session) == {:error, :not_found}
  end

  test "[RM_7_5] lists and deletes only the tokens of their user" do
    ada = register!("ada@example.com")
    grace = register!("grace@example.com")
    {:ok, first} = PersonalTokenStore.insert(ada, hash(), "CLI")
    {:ok, second} = PersonalTokenStore.insert(ada, hash(), "httpyac")
    :ok = SessionStore.insert(ada, hash())
    {:ok, other} = PersonalTokenStore.insert(grace, hash(), "CLI")

    assert ada |> PersonalTokenStore.list() |> Enum.map(& &1.name) == ["CLI", "httpyac"]
    assert PersonalTokenStore.delete(ada, other.public_id) == {:error, :not_found}
    assert PersonalTokenStore.delete(ada, first.public_id) == :ok
    assert ada |> PersonalTokenStore.list() |> Enum.map(& &1.public_id) == [second.public_id]
  end
end
