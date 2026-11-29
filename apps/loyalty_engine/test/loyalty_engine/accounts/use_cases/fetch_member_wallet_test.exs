defmodule LoyaltyEngine.Accounts.UseCases.FetchMemberWalletTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  import Mox

  alias LoyaltyEngine.Accounts
  alias LoyaltyEngine.Accounts.Adapters.Ecto.MemberStore
  alias LoyaltyEngine.Accounts.MemberFetcherMock
  alias LoyaltyEngine.Accounts.MemberListerMock
  alias LoyaltyEngine.Accounts.MemberRegistrarMock
  alias LoyaltyEngine.Loyalty.Adapters.Ecto.WalletStore
  alias LoyaltyEngine.Loyalty.WalletFetcherMock
  alias LoyaltyEngine.Loyalty.WalletOpenerMock

  setup :verify_on_exit!

  setup do
    for mock <- [MemberRegistrarMock, MemberListerMock, MemberFetcherMock],
        do: stub_with(mock, MemberStore)

    for mock <- [WalletOpenerMock, WalletFetcherMock], do: stub_with(mock, WalletStore)
    :ok
  end

  test "[RM_5_3] reads a registered member, their wallet, and the member list" do
    {:ok, %{member: member, wallet: wallet}} =
      Accounts.register(%{name: "Ada Lovelace", email: "ada@example.com"})

    assert Accounts.fetch_member(member.public_id) == {:ok, member}
    assert Accounts.fetch_member_wallet(member.public_id) == {:ok, wallet}
    assert {:ok, %{entries: [^member], total: 1}} = Accounts.list_members(%{})
  end
end
