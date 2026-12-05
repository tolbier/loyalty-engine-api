defmodule LoyaltyEngine.PartnersTest do
  use ExUnit.Case, async: true

  @moduletag :unit

  import Mox

  alias LoyaltyEngine.Partners
  alias LoyaltyEngine.Partners.Partner
  alias LoyaltyEngine.Partners.PartnerFetcherMock
  alias LoyaltyEngine.Partners.PartnerRegistrarMock

  setup :verify_on_exit!

  @partner %Partner{public_id: "4c2a1f1e-3b5d-4e6f-8a9b-0c1d2e3f4a5b", name: "Acme"}

  test "[RM_7_6] registers a partner with a trimmed name through the configured store" do
    expect(PartnerRegistrarMock, :register, fn %Ecto.Changeset{valid?: true} = changeset ->
      assert Ecto.Changeset.get_field(changeset, :name) == "Acme"
      {:ok, @partner}
    end)

    assert Partners.register(%{name: " Acme "}) == {:ok, @partner}
  end

  test "[RM_7_6] rejects an invalid name without reaching the store, and passes on a taken one" do
    assert Partners.register(%{name: " "}) == {:error, {:invalid, %{name: :required}}}

    assert Partners.register(%{name: String.duplicate("a", 101)}) ==
             {:error, {:invalid, %{name: :too_long}}}

    expect(PartnerRegistrarMock, :register, fn _changeset -> {:error, :name_taken} end)
    assert Partners.register(%{name: "Acme"}) == {:error, :name_taken}
  end

  test "[RM_7_6] fetches a partner by public id, and an id that is not a UUID is not found" do
    expect(PartnerFetcherMock, :fetch, fn "4c2a1f1e-3b5d-4e6f-8a9b-0c1d2e3f4a5b" ->
      {:ok, @partner}
    end)

    assert Partners.fetch_partner("4C2A1F1E-3B5D-4E6F-8A9B-0C1D2E3F4A5B") == {:ok, @partner}
    assert Partners.fetch_partner("42") == {:error, :not_found}
  end

  test "[RM_7_6] names the demo partner that owns the demo program" do
    assert {:ok, _uuid} = Ecto.UUID.cast(Partners.demo_partner_id())
  end
end
