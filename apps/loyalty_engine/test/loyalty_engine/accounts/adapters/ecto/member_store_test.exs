defmodule LoyaltyEngine.Accounts.Adapters.Ecto.MemberStoreTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  import LoyaltyEngine.SqlConstraints

  alias LoyaltyEngine.Accounts.Adapters.Ecto.MemberStore
  alias LoyaltyEngine.Accounts.Member
  alias LoyaltyEngine.Infrastructure.Page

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

  describe "list/1" do
    setup do
      members =
        for n <- 1..3 do
          {:ok, member} =
            %{name: "Member #{n}", email: "member#{n}@example.com"}
            |> Member.registration_changeset()
            |> MemberStore.register()

          member
        end

      %{members: members}
    end

    test "[RM_5_3] lists members in a stable order", %{members: members} do
      {:ok, page} = Page.new(%{})

      assert %{entries: entries, total: 3} = MemberStore.list(page)
      assert Enum.map(entries, & &1.id) == Enum.map(members, & &1.id)
    end

    test "[RM_5_3] returns the requested page and the total", %{members: [_, _, third]} do
      {:ok, page} = Page.new(%{number: 2, size: 2})

      assert %{entries: [%Member{id: id}], total: 3} = MemberStore.list(page)
      assert id == third.id
    end

    test "[RM_5_3] returns no entries after the last page" do
      {:ok, page} = Page.new(%{number: 3, size: 2})

      assert MemberStore.list(page) == %{entries: [], total: 3}
    end
  end

  describe "fetch/1" do
    test "[RM_5_3] fetches a member by public id" do
      {:ok, member} = MemberStore.register(Member.registration_changeset(@registration))

      assert MemberStore.fetch(member.public_id) == {:ok, member}
    end

    test "[RM_5_3] returns not found for an unknown public id" do
      assert MemberStore.fetch(Ecto.UUID.generate()) == {:error, :not_found}
    end
  end
end
