defmodule LoyaltyEngine.LoyaltyTest do
  use ExUnit.Case, async: true

  @moduletag :unit

  import Mox

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Loyalty
  alias LoyaltyEngine.Loyalty.Wallet
  alias LoyaltyEngine.Loyalty.WalletFetcherMock
  alias LoyaltyEngine.Loyalty.WalletListerMock
  alias LoyaltyEngine.Loyalty.WalletOpenerMock

  setup :verify_on_exit!

  test "[RM_5_6] fetches a wallet by public id through the configured store" do
    wallet = %Wallet{public_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5", balance: 0}

    expect(WalletFetcherMock, :fetch, fn "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5" ->
      {:ok, wallet}
    end)

    assert Loyalty.fetch_wallet(wallet.public_id) == {:ok, wallet}
  end

  test "[RM_5_6] returns not found for a wallet id that is not a UUID, without a lookup" do
    assert Loyalty.fetch_wallet("42") == {:error, :not_found}
  end

  test "[RM_5_6] lists the wallets of a member one page at a time" do
    wallet = %Wallet{public_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5", balance: 0}

    expect(WalletListerMock, :list_by_member, fn "6f1d5c7a-8f0c-4a7b-9d3e-0a1b2c3d4e5f",
                                                 %Page{number: 1, size: 20} ->
      %{entries: [wallet], total: 1}
    end)

    assert Loyalty.list_wallets("6F1D5C7A-8F0C-4A7B-9D3E-0A1B2C3D4E5F", %{}) ==
             {:ok,
              %{
                entries: [wallet],
                total: 1,
                page: %Page{number: 1, size: 20},
                member_id: "6f1d5c7a-8f0c-4a7b-9d3e-0a1b2c3d4e5f"
              }}
  end

  test "[RM_5_6] returns not found for a member id that is not a UUID, without a lookup" do
    assert Loyalty.list_wallets("42", %{}) == {:error, :not_found}
  end

  test "[RM_5_6] rejects an invalid page without listing wallets" do
    assert Loyalty.list_wallets("6f1d5c7a-8f0c-4a7b-9d3e-0a1b2c3d4e5f", %{number: 0}) ==
             {:error, :invalid_page}
  end

  test "[RM_5_6] opens a wallet for the public id of a member" do
    wallet = %Wallet{public_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5", balance: 0}

    expect(WalletOpenerMock, :open, fn "6f1d5c7a-8f0c-4a7b-9d3e-0a1b2c3d4e5f" -> {:ok, wallet} end)

    assert Loyalty.open_wallet("6f1d5c7a-8f0c-4a7b-9d3e-0a1b2c3d4e5f") == {:ok, wallet}
  end

  test "[RM_5_6] lists the wallets of several members, with an empty list for a member without one" do
    with_wallet = "6f1d5c7a-8f0c-4a7b-9d3e-0a1b2c3d4e5f"
    without_wallet = "7a2e6d8b-9f1d-4b8c-8e4f-1b2c3d4e5f60"
    wallet = %Wallet{public_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5", member_id: with_wallet}

    expect(WalletListerMock, :list_by_members, fn [^with_wallet, ^without_wallet] ->
      %{with_wallet => [wallet]}
    end)

    assert Loyalty.list_wallets_by_members([with_wallet, without_wallet]) ==
             %{with_wallet => [wallet], without_wallet => []}
  end
end
