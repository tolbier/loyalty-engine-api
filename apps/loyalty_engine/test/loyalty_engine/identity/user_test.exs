defmodule LoyaltyEngine.Identity.UserTest do
  use ExUnit.Case, async: true

  @moduletag :unit

  alias LoyaltyEngine.Identity.User

  test "[RM_7_5] a registration trims the email and is not an operator by default" do
    changeset = User.registration_changeset(%{email: "  ada@example.com "})

    assert changeset.valid?
    assert Ecto.Changeset.get_field(changeset, :email) == "ada@example.com"
    assert Ecto.Changeset.get_field(changeset, :operator) == false
  end

  test "[RM_7_5] a registration requires an email with a basic format" do
    assert User.error_codes(User.registration_changeset(%{})) == %{email: :required}

    assert User.error_codes(User.registration_changeset(%{email: "ada"})) ==
             %{email: :invalid_format}

    assert User.error_codes(User.registration_changeset(%{email: "ada\0@example.com"})) ==
             %{email: :invalid_format}
  end

  test "[RM_7_5] a registration treats input that is not a map as empty" do
    assert User.error_codes(User.registration_changeset("ada@example.com")) == %{email: :required}
  end

  test "[RM_7_5] an operator has the operator role, and another user no role yet" do
    assert User.roles(%User{operator: true}) == [:operator]
    assert User.roles(%User{operator: false}) == []
  end
end
