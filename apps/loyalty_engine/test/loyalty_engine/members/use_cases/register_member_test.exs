defmodule LoyaltyEngine.Members.UseCases.RegisterMemberTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  import Mox

  alias LoyaltyEngine.Ledger
  alias LoyaltyEngine.Ledger.Adapters.Ecto.WalletStore
  alias LoyaltyEngine.Ledger.WalletStoreMock
  alias LoyaltyEngine.Members
  alias LoyaltyEngine.Members.Adapters.Ecto.MemberStore
  alias LoyaltyEngine.Members.MemberStoreMock

  setup :verify_on_exit!

  setup do
    stub_with(MemberStoreMock, MemberStore)
    :ok
  end

  test "[RM_5_8] leaves no member when the wallet cannot be opened" do
    expect(WalletStoreMock, :open, fn _member_id -> {:error, :wallet_exists} end)

    assert Members.register(%{name: "Ada Lovelace", email: "ada@example.com"}) ==
             {:error, :wallet_exists}

    assert count("members") == 0
    assert count("wallets") == 0
  end

  test "[RM_5_8] a registered member and their wallet can be read back from both contexts" do
    stub_with(WalletStoreMock, WalletStore)

    {:ok, %{member: member, wallet: wallet}} =
      Members.register(%{name: "Ada Lovelace", email: "ada@example.com"})

    assert Members.fetch_member(member.public_id) == {:ok, member}
    assert {:ok, %{entries: [^member], total: 1}} = Members.list_members(%{})
    assert {:ok, %{entries: [^wallet], total: 1}} = Ledger.list_wallets(member.public_id, %{})
    assert Ledger.fetch_wallet(wallet.public_id) == {:ok, wallet}
  end

  test "[RM_6_13] creates a member with their wallet, without accounts, in both contexts" do
    stub_with(WalletStoreMock, WalletStore)

    assert {:ok, %{member: member, wallet: wallet}} =
             Members.register(%{name: "Ada Lovelace", email: "ada@example.com"})

    assert member.name == "Ada Lovelace"
    assert wallet.accounts == []
    assert count("members") == 1
    assert count("wallets") == 1
  end

  defp count(table) do
    %{rows: [[count]]} = Repo.query!("SELECT count(*) FROM #{table}")
    count
  end

  test "[RM_6_22] rejects a name with a NUL character and stores nothing" do
    assert Members.register(%{name: "Ada\0", email: "ada@example.com"}) ==
             {:error, {:invalid, %{name: :invalid_format}}}

    assert count("members") == 0
  end
end
