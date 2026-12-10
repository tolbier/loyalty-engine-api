defmodule LoyaltyEngine.Imports.UseCases.ApplyRowTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  import ExUnit.CaptureLog
  import LoyaltyEngine.PortDoubles, only: [stub_with_adapter: 1]
  import Mox

  alias LoyaltyEngine.Imports.Import
  alias LoyaltyEngine.Imports.Row
  alias LoyaltyEngine.Imports.UseCases.ApplyRow
  alias LoyaltyEngine.Ledger.Adapters.Ecto.WalletStore
  alias LoyaltyEngine.Members
  alias LoyaltyEngine.Members.Adapters.Ecto.MemberStore
  alias LoyaltyEngine.Members.MemberDirectoryMock
  alias LoyaltyEngine.Partners
  alias LoyaltyEngine.Partners.Adapters.Ecto.PartnerStore
  alias LoyaltyEngine.SqlConstraints

  setup :verify_on_exit!

  # The enrolment notifier's double has no stub, so a notice fails the test.
  setup do
    for adapter <- [MemberStore, WalletStore, PartnerStore], do: stub_with_adapter(adapter)
    :ok
  end

  defp apply_customer(reference, data) do
    ApplyRow.call(%Row{
      id: 1,
      import: %Import{partner_id: Partners.demo_partner_id()},
      record: :customer,
      customer_reference: reference,
      data: data
    })
  end

  defp ada(changes \\ %{}),
    do:
      apply_customer("C-1", Map.merge(%{"name" => "Ada", "email" => "ada@example.com"}, changes))

  defp enrolments do
    {:ok, %{entries: entries}} = Members.list_members(Partners.demo_partner_id(), %{})
    Enum.map(entries, &{&1.customer_reference, &1.name, &1.email})
  end

  test "[RM_10_3] enrols an unknown customer with their wallet, once" do
    assert ada() == :applied
    assert ada() == :applied

    assert enrolments() == [{"C-1", "Ada", "ada@example.com"}]
    assert SqlConstraints.count("wallets") == 1
  end

  test "[RM_10_3] changes only the name of a known customer" do
    :applied = ada()

    assert ada(%{"name" => "Ada Lovelace", "email" => " ADA@example.com "}) == :applied
    assert enrolments() == [{"C-1", "Ada Lovelace", "ada@example.com"}]
  end

  test "[RM_10_3] a missing or blank name or email changes nothing of a known customer" do
    :applied = ada()

    for blank <- [nil, " "] do
      assert ada(%{"name" => blank, "email" => blank}) == :applied
    end

    assert enrolments() == [{"C-1", "Ada", "ada@example.com"}]
  end

  test "[RM_10_3] fails a known customer with another email, and keeps their name" do
    :applied = ada()

    assert ada(%{"name" => "Eve", "email" => "eve@example.com"}) == {:failed, "email_mismatch"}
    assert enrolments() == [{"C-1", "Ada", "ada@example.com"}]
  end

  test "[RM_10_3] fails a customer whose email another reference of the partner has" do
    :applied = ada()

    assert apply_customer("C-2", %{"name" => "Ada", "email" => "ada@example.com"}) ==
             {:failed, "already_enrolled"}
  end

  test "[RM_10_3] fails a customer with invalid data, naming the first field" do
    assert ada(%{"name" => nil, "email" => nil}) == {:failed, "name_required"}
    assert ada(%{"email" => nil}) == {:failed, "email_required"}
    assert ada(%{"email" => "nope"}) == {:failed, "email_invalid_format"}

    assert apply_customer(String.duplicate("x", 101), %{
             "name" => "Ada",
             "email" => "ada@example.com"
           }) == {:failed, "customer_reference_too_long"}

    :applied = ada()
    assert ada(%{"name" => String.duplicate("x", 101)}) == {:failed, "name_too_long"}
  end

  test "[RM_10_3] tries an unexpected error three times, and then fails the row" do
    expect(MemberDirectoryMock, :fetch_enrolment_by_reference, 3, fn _partner, _reference ->
      raise "boom"
    end)

    assert capture_log(fn -> assert ada() == {:failed, "internal_error"} end) =~ "boom"
  end

  test "[RM_10_3] applies a row whose unexpected error does not repeat" do
    expect(MemberDirectoryMock, :fetch_enrolment_by_reference, fn _partner, _reference ->
      raise "boom"
    end)

    # An expectation drops the stub set before it.
    stub_with_adapter(MemberStore)

    assert capture_log(fn -> assert ada() == :applied end) =~ "boom"
  end
end
