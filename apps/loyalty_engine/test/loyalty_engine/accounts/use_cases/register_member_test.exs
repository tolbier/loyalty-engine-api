defmodule LoyaltyEngine.Accounts.UseCases.RegisterMemberTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  import Mox

  alias LoyaltyEngine.Accounts
  alias LoyaltyEngine.Accounts.Adapters.Ecto.MemberStore
  alias LoyaltyEngine.Accounts.MemberRegistrarMock
  alias LoyaltyEngine.Loyalty.Adapters.Ecto.WalletStore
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
end
