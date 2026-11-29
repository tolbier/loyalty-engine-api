defmodule LoyaltyEngine.Accounts.UseCases.RegisterMemberTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  import Mox

  alias LoyaltyEngine.Accounts
  alias LoyaltyEngine.Accounts.Adapters.Ecto.MemberStore
  alias LoyaltyEngine.Accounts.MemberFetcherMock
  alias LoyaltyEngine.Accounts.MemberListerMock
  alias LoyaltyEngine.Accounts.MemberRegistrarMock
  alias LoyaltyEngine.Loyalty
  alias LoyaltyEngine.Loyalty.Adapters.Ecto.WalletStore
  alias LoyaltyEngine.Loyalty.WalletFetcherMock
  alias LoyaltyEngine.Loyalty.WalletListerMock
  alias LoyaltyEngine.Loyalty.WalletOpenerMock

  setup :verify_on_exit!

  setup do
    stub_with(MemberRegistrarMock, MemberStore)
    :ok
  end

  test "[RM_5_2] creates a member with their wallet in both contexts" do
    stub_with(WalletOpenerMock, WalletStore)

    assert {:ok, %{member: member, wallet: wallet}} =
             Accounts.register(%{name: "Ada Lovelace", email: "ada@example.com"})

    assert member.name == "Ada Lovelace"
    assert wallet.balance == 0
    assert count("members") == 1
    assert count("wallets") == 1
  end

  test "[RM_5_2] leaves no member when the wallet cannot be opened" do
    expect(WalletOpenerMock, :open, fn _member_id -> {:error, :wallet_exists} end)

    assert Accounts.register(%{name: "Ada Lovelace", email: "ada@example.com"}) ==
             {:error, :wallet_exists}

    assert count("members") == 0
    assert count("wallets") == 0
  end

  defp count(table) do
    %{rows: [[count]]} = Repo.query!("SELECT count(*) FROM #{table}")
    count
  end

  test "[RM_5_6] a registered member and their wallet can be read back from both contexts" do
    stub_with(WalletOpenerMock, WalletStore)
    for mock <- [MemberListerMock, MemberFetcherMock], do: stub_with(mock, MemberStore)
    for mock <- [WalletFetcherMock, WalletListerMock], do: stub_with(mock, WalletStore)

    {:ok, %{member: member, wallet: wallet}} =
      Accounts.register(%{name: "Ada Lovelace", email: "ada@example.com"})

    assert Accounts.fetch_member(member.public_id) == {:ok, member}
    assert {:ok, %{entries: [^member], total: 1}} = Accounts.list_members(%{})
    assert {:ok, %{entries: [^wallet], total: 1}} = Loyalty.list_wallets(member.public_id, %{})
    assert Loyalty.fetch_wallet(wallet.public_id) == {:ok, wallet}
  end
end
