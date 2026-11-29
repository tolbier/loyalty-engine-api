defmodule LoyaltyEngine.LoyaltyTest do
  use ExUnit.Case, async: true

  @moduletag :unit

  import Mox

  alias LoyaltyEngine.Loyalty
  alias LoyaltyEngine.Loyalty.Wallet
  alias LoyaltyEngine.Loyalty.WalletFetcherMock
  alias LoyaltyEngine.Loyalty.WalletOpenerMock

  setup :verify_on_exit!

  test "[RM_5_2] opens a wallet through the configured store" do
    wallet = %Wallet{public_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5", balance: 0}
    expect(WalletOpenerMock, :open, fn 7 -> {:ok, wallet} end)

    assert Loyalty.open_wallet(7) == {:ok, wallet}
  end

  test "[RM_5_3] fetches the wallet of a member through the configured store" do
    wallet = %Wallet{public_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5", balance: 0}
    expect(WalletFetcherMock, :fetch_by_member, fn 7 -> {:ok, wallet} end)

    assert Loyalty.fetch_wallet(7) == {:ok, wallet}
  end
end
