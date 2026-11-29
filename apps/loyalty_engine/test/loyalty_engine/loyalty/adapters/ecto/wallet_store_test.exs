defmodule LoyaltyEngine.Loyalty.Adapters.Ecto.WalletStoreTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  import LoyaltyEngine.SqlConstraints

  alias LoyaltyEngine.Loyalty.Adapters.Ecto.WalletStore
  alias LoyaltyEngine.Loyalty.Wallet

  @insert_wallet "INSERT INTO wallets (public_id, member_id, inserted_at) " <>
                   "VALUES (gen_random_uuid(), $1, now())"

  setup do
    %{member_id: insert_member!("ada@example.com")}
  end

  test "[RM_5_2] opens a wallet with a public id and a zero balance", %{member_id: member_id} do
    assert {:ok, %Wallet{public_id: public_id, balance: 0}} = WalletStore.open(member_id)
    assert {:ok, _} = Ecto.UUID.cast(public_id)
    assert count("wallets") == 1
  end

  test "[RM_5_2] rejects a second wallet for the same member", %{member_id: member_id} do
    assert {:ok, _wallet} = WalletStore.open(member_id)

    assert WalletStore.open(member_id) == {:error, :wallet_exists}
    assert count("wallets") == 1
  end

  describe "wallets table constraints" do
    test "[RM_5_2] reject a wallet for a member that does not exist" do
      assert error_code(@insert_wallet, [-1]) == :foreign_key_violation
    end

    test "[RM_5_2] reject deleting a member that has a wallet", %{member_id: member_id} do
      assert {:ok, _wallet} = WalletStore.open(member_id)

      assert error_code("DELETE FROM members WHERE id = $1", [member_id]) == :restrict_violation
    end
  end

  test "[RM_5_3] fetches the wallet of a member", %{member_id: member_id} do
    {:ok, wallet} = WalletStore.open(member_id)

    assert WalletStore.fetch_by_member(member_id) == {:ok, wallet}
  end

  test "[RM_5_3] returns not found when the member has no wallet", %{member_id: member_id} do
    assert WalletStore.fetch_by_member(member_id) == {:error, :not_found}
  end
end
