defmodule LoyaltyEngine.Accounts.Adapters.Ecto.MemberStoreTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  import LoyaltyEngine.SqlConstraints

  alias LoyaltyEngine.Accounts.Adapters.Ecto.MemberStore
  alias LoyaltyEngine.Accounts.Member

  @registration %{name: "Ada Lovelace", email: "ada@example.com"}
  @insert_member "INSERT INTO members (public_id, name, email, inserted_at, updated_at) " <>
                   "VALUES (gen_random_uuid(), $1, $2, now(), now())"

  test "[RM_5_2] creates a member with a public id" do
    assert {:ok, %Member{} = member} =
             MemberStore.register(Member.registration_changeset(@registration))

    assert member.name == "Ada Lovelace"
    assert member.email == "ada@example.com"
    assert is_integer(member.id)
    assert {:ok, _} = Ecto.UUID.cast(member.public_id)
    assert count("members") == 1
  end

  test "[RM_5_2] rejects an email already used by another member, without regard to case" do
    assert {:ok, _member} = MemberStore.register(Member.registration_changeset(@registration))

    assert %{name: "Another Ada", email: "ADA@example.com"}
           |> Member.registration_changeset()
           |> MemberStore.register() ==
             {:error, :email_taken}

    assert count("members") == 1
  end

  describe "members table constraints" do
    setup do
      {:ok, member} = MemberStore.register(Member.registration_changeset(@registration))
      %{member: member}
    end

    test "[RM_5_2] reject a name longer than 100 characters" do
      assert error_code(@insert_member, [String.duplicate("a", 101), "long@example.com"]) ==
               :check_violation
    end

    test "[RM_5_2] reject an empty name" do
      assert error_code(@insert_member, ["", "empty@example.com"]) == :check_violation
    end

    test "[RM_5_2] reject a member without an email" do
      assert error_code(@insert_member, ["No Email", nil]) == :not_null_violation
    end

    test "[RM_5_2] reject an email that differs only in case" do
      assert error_code(@insert_member, ["Other", "Ada@Example.com"]) == :unique_violation
    end

    test "[RM_5_2] reject a repeated public id", %{member: member} do
      assert error_code(
               "INSERT INTO members (public_id, name, email, inserted_at, updated_at) " <>
                 "VALUES ($1, 'Copy', 'copy@example.com', now(), now())",
               [Ecto.UUID.dump!(member.public_id)]
             ) == :unique_violation
    end
  end
end
