defmodule LoyaltyEngine.Identity.ApiKeyTest do
  use ExUnit.Case, async: true

  @moduletag :unit

  alias LoyaltyEngine.Identity.ApiKey

  @partner "4c2a1f1e-3b5d-4e6f-8a9b-0c1d2e3f4a5b"

  test "[RM_7_8] generates le_live_<lookup id>_<secret> and the hash of the whole secret" do
    %{secret: secret, lookup_id: lookup_id, secret_hash: secret_hash} = ApiKey.generate()

    assert secret =~ ~r/\Ale_live_[a-z2-7]{16}_[A-Za-z0-9_-]{43}\z/
    assert String.starts_with?(secret, "le_live_" <> lookup_id <> "_")
    assert secret_hash == :crypto.hash(:sha256, secret)
    refute ApiKey.generate().secret == secret
  end

  test "[RM_7_8] reads the lookup id of a secret, whose random part may contain _" do
    assert ApiKey.lookup_id("le_live_abc_se_cr_et") == {:ok, "abc"}

    for invalid <- ["le_live_abc", "le_live__secret", "le_live_abc_", "le_pat_x", nil, 42] do
      assert ApiKey.lookup_id(invalid) == :error
    end
  end

  test "[RM_7_8] tells an API key from other bearer tokens by its prefix" do
    assert ApiKey.api_key?("le_live_abc_secret")
    refute ApiKey.api_key?("le_pat_secret")
    refute ApiKey.api_key?(nil)
  end

  test "[RM_7_8] matches only the secret whose hash is stored" do
    %{secret: secret, secret_hash: secret_hash} = ApiKey.generate()
    api_key = %ApiKey{secret_hash: secret_hash}

    assert ApiKey.matches?(api_key, secret)
    refute ApiKey.matches?(api_key, secret <> "x")
  end

  test "[RM_7_8] a new key of the partner needs a trimmed name of 1 to 100 characters" do
    generated = ApiKey.generate()
    changeset = ApiKey.create_changeset(@partner, generated, nil, %{name: " Shop "})

    assert changeset.valid?

    assert %ApiKey{partner_id: @partner, name: "Shop"} =
             key = Ecto.Changeset.apply_changes(changeset)

    assert key.lookup_id == generated.lookup_id
    assert key.secret_hash == generated.secret_hash

    for {attrs, error} <- [
          {%{}, :required},
          {%{name: "  "}, :required},
          {"Shop", :required},
          {%{name: String.duplicate("a", 101)}, :too_long},
          {%{name: "Shop\0"}, :invalid_format}
        ] do
      changeset = ApiKey.create_changeset(@partner, generated, nil, attrs)
      assert ApiKey.error_codes(changeset) == %{name: error}
    end
  end
end
