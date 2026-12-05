defmodule LoyaltyEngine.IdentityTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  import Mox
  import LoyaltyEngine.PortDoubles, only: [stub_with_adapter: 1]

  alias LoyaltyEngine.Identity
  alias LoyaltyEngine.Identity.Adapters.Ecto.PersonalTokenStore
  alias LoyaltyEngine.Identity.Adapters.Ecto.SessionStore
  alias LoyaltyEngine.Identity.Adapters.Ecto.SignInLinkStore
  alias LoyaltyEngine.Identity.Adapters.Ecto.UserStore
  alias LoyaltyEngine.Identity.SignInLinkSenderMock

  setup :verify_on_exit!

  setup do
    stub_with_adapter(UserStore)
    stub_with_adapter(SignInLinkStore)
    stub_with_adapter(SessionStore)
    stub_with_adapter(PersonalTokenStore)
    :ok
  end

  # Requests a link for the email and returns the token the email carries.
  defp emailed_token(email) do
    test = self()

    expect(SignInLinkSenderMock, :deliver, fn to, link ->
      send(test, {:link, to, link})
      :ok
    end)

    assert Identity.request_sign_in_link(email) == :ok
    assert_received {:link, _to, "https://app.test/sign-in#token=" <> token}
    token
  end

  test "[RM_7_5] registers a user, and an operator has the operator role" do
    assert {:ok, user} = Identity.register_user(%{email: "ada@example.com", operator: true})
    assert Identity.roles(user) == [:operator]

    assert Identity.register_user(%{email: "ADA@example.com"}) == {:error, :email_taken}

    assert Identity.register_user(%{email: "ada"}) ==
             {:error, {:invalid, %{email: :invalid_format}}}
  end

  test "[RM_7_5] emails a sign-in link to a known user, at their stored email" do
    {:ok, _user} = Identity.register_user(%{email: "ada@example.com"})
    test = self()

    expect(SignInLinkSenderMock, :deliver, fn to, _link ->
      send(test, {:to, to})
      :ok
    end)

    assert Identity.request_sign_in_link(" ADA@example.com ") == :ok
    assert_received {:to, "ada@example.com"}
  end

  test "[RM_7_5] answers the same for an unknown email and sends nothing" do
    expect(SignInLinkSenderMock, :deliver, 0, fn _to, _link -> :ok end)

    assert Identity.request_sign_in_link("nobody@example.com") == :ok
  end

  test "[RM_7_5] answers the same when the email cannot be sent" do
    {:ok, _user} = Identity.register_user(%{email: "ada@example.com"})
    expect(SignInLinkSenderMock, :deliver, fn _to, _link -> {:error, :unavailable} end)

    assert ExUnit.CaptureLog.capture_log(fn ->
             assert Identity.request_sign_in_link("ada@example.com") == :ok
           end) =~ "sign-in link"
  end

  test "[RM_7_5] requires an email to request a link" do
    for email <- [nil, "", "  ", 42] do
      assert Identity.request_sign_in_link(email) == {:error, {:invalid, %{email: :required}}}
    end
  end

  test "[RM_7_5] signs in once with the emailed token and authenticates the session" do
    {:ok, user} = Identity.register_user(%{email: "ada@example.com"})
    token = emailed_token("ada@example.com")

    assert {:ok, %{user: ^user, session_token: session}} = Identity.sign_in(token)
    assert Identity.sign_in(token) == {:error, :invalid_link}
    assert Identity.authenticate(:session, session) == {:ok, user}

    assert Identity.sign_out(session) == :ok
    assert Identity.authenticate(:session, session) == {:error, :unauthenticated}
  end

  test "[RM_7_5] does not sign in with an unknown token, nor authenticate a link token" do
    {:ok, _user} = Identity.register_user(%{email: "ada@example.com"})
    token = emailed_token("ada@example.com")

    assert Identity.authenticate(:session, token) == {:error, :unauthenticated}
    assert Identity.sign_in("unknown") == {:error, :invalid_link}
    assert Identity.sign_in(nil) == {:error, :invalid_link}
  end

  test "[RM_7_5] creates, lists, authenticates, and revokes personal tokens" do
    {:ok, user} = Identity.register_user(%{email: "ada@example.com"})

    assert {:ok, %{token: token, secret: "le_pat_" <> _ = secret}} =
             Identity.create_personal_token(user, %{name: " CLI "})

    assert token.name == "CLI"
    assert Identity.authenticate(:personal, secret) == {:ok, user}
    assert Identity.authenticate(:session, secret) == {:error, :unauthenticated}
    assert Identity.list_personal_tokens(user) == [token]

    assert Identity.revoke_personal_token(user, token.public_id) == :ok
    assert Identity.authenticate(:personal, secret) == {:error, :unauthenticated}
    assert Identity.revoke_personal_token(user, token.public_id) == {:error, :not_found}
    assert Identity.revoke_personal_token(user, "42") == {:error, :not_found}
  end

  test "[RM_7_5] a personal token needs a name of at most 100 characters" do
    {:ok, user} = Identity.register_user(%{email: "ada@example.com"})

    assert Identity.create_personal_token(user, %{}) == {:error, {:invalid, %{name: :required}}}

    assert Identity.create_personal_token(user, %{name: String.duplicate("a", 101)}) ==
             {:error, {:invalid, %{name: :too_long}}}
  end
end
