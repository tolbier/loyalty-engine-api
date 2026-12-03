defmodule LoyaltyEngine.Members.MemberTest do
  use ExUnit.Case, async: true

  @moduletag :unit

  alias LoyaltyEngine.Members.Member

  test "[RM_5_2] accepts a valid registration and trims spaces" do
    assert validate(%{name: "  Ada Lovelace ", email: " ada@example.com "}) ==
             {:ok, %{name: "Ada Lovelace", email: "ada@example.com"}}
  end

  test "[RM_5_2] requires the name and the email" do
    assert validate(%{}) ==
             {:error, {:invalid, %{name: :required, email: :required}}}
  end

  test "[RM_5_2] treats blank values as missing" do
    assert validate(%{name: "   ", email: ""}) ==
             {:error, {:invalid, %{name: :required, email: :required}}}
  end

  test "[RM_5_2] accepts a name of 100 characters" do
    name = String.duplicate("a", 100)

    assert {:ok, %{name: ^name}} = validate(%{name: name, email: "a@example.com"})
  end

  test "[RM_5_2] rejects a name longer than 100 characters" do
    assert validate(%{name: String.duplicate("a", 101), email: "a@example.com"}) ==
             {:error, {:invalid, %{name: :too_long}}}
  end

  for email <- ["ada", "ada@", "@example.com", "ada@example", "ada lovelace@example.com"] do
    test "[RM_5_2] rejects #{inspect(email)} as email" do
      assert validate(%{name: "Ada", email: unquote(email)}) ==
               {:error, {:invalid, %{email: :invalid_format}}}
    end
  end

  test "[RM_5_2] rejects values that are not strings" do
    assert validate(%{name: 42, email: :ada}) ==
             {:error, {:invalid, %{name: :invalid_format, email: :invalid_format}}}
  end

  test "[RM_5_2] rejects input that is not a map" do
    assert validate("Ada") ==
             {:error, {:invalid, %{name: :required, email: :required}}}
  end

  test "[RM_5_2] declares the unique email index of the members table" do
    changeset = Member.registration_changeset(%{name: "Ada", email: "ada@example.com"})

    assert [%{constraint: "members_lower_email_index", field: :email, type: :unique}] =
             changeset.constraints
  end

  defp validate(attrs) do
    changeset = Member.registration_changeset(attrs)

    if changeset.valid?,
      do: {:ok, Ecto.Changeset.apply_changes(changeset) |> Map.take([:name, :email])},
      else: {:error, {:invalid, Member.error_codes(changeset)}}
  end

  # "e" followed by a combining acute accent: one grapheme, two code points.
  @decomposed_e "e\u0301"

  test "[RM_5_7] accepts a name of 100 code points, as the database counts them" do
    name = String.duplicate(@decomposed_e, 50)

    assert {:ok, %{name: ^name}} = validate(%{name: name, email: "a@example.com"})
  end

  test "[RM_5_7] rejects a name of 101 code points with too_long" do
    name = String.duplicate(@decomposed_e, 50) <> "a"

    assert validate(%{name: name, email: "a@example.com"}) ==
             {:error, {:invalid, %{name: :too_long}}}
  end

  test "[RM_6_22] rejects NUL characters in the name and the email with invalid_format" do
    assert validate(%{name: "Ada\0", email: "ada\0@example.com"}) ==
             {:error, {:invalid, %{name: :invalid_format, email: :invalid_format}}}
  end
end
