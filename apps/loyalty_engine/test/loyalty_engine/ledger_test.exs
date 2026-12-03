defmodule LoyaltyEngine.LedgerTest do
  use ExUnit.Case, async: true

  @moduletag :unit

  import Mox

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Ledger
  alias LoyaltyEngine.Ledger.Discrepancy
  alias LoyaltyEngine.Ledger.LedgerReconcilerMock
  alias LoyaltyEngine.Ledger.MovementRequest
  alias LoyaltyEngine.Ledger.PointsEarnerMock
  alias LoyaltyEngine.Ledger.PointsRedeemerMock
  alias LoyaltyEngine.Ledger.ReversalRequest
  alias LoyaltyEngine.Ledger.Transaction
  alias LoyaltyEngine.Ledger.TransactionFetcherMock
  alias LoyaltyEngine.Ledger.TransactionListerMock
  alias LoyaltyEngine.Ledger.TransactionReverserMock
  alias LoyaltyEngine.Ledger.Wallet
  alias LoyaltyEngine.Ledger.WalletFetcherMock
  alias LoyaltyEngine.Ledger.WalletListerMock
  alias LoyaltyEngine.Ledger.WalletOpenerMock

  setup :verify_on_exit!

  test "[RM_5_6] returns not found for a wallet id that is not a UUID, without a lookup" do
    assert Ledger.fetch_wallet("42") == {:error, :not_found}
  end

  test "[RM_5_6] returns not found for a member id that is not a UUID, without a lookup" do
    assert Ledger.list_wallets("42", %{}) == {:error, :not_found}
  end

  test "[RM_5_6] rejects an invalid page without listing wallets" do
    assert Ledger.list_wallets("6f1d5c7a-8f0c-4a7b-9d3e-0a1b2c3d4e5f", %{number: 0}) ==
             {:error, :invalid_page}
  end

  test "[RM_5_8] fetches a wallet by public id through the configured store" do
    wallet = %Wallet{public_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5"}

    expect(WalletFetcherMock, :fetch, fn "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5" ->
      {:ok, wallet}
    end)

    assert Ledger.fetch_wallet(wallet.public_id) == {:ok, wallet}
  end

  test "[RM_5_8] lists the wallets of a member one page at a time" do
    wallet = %Wallet{public_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5"}

    expect(WalletListerMock, :list_by_member, fn "6f1d5c7a-8f0c-4a7b-9d3e-0a1b2c3d4e5f",
                                                 %Page{number: 1, size: 20} ->
      %{entries: [wallet], total: 1}
    end)

    assert Ledger.list_wallets("6F1D5C7A-8F0C-4A7B-9D3E-0A1B2C3D4E5F", %{}) ==
             {:ok,
              %{
                entries: [wallet],
                total: 1,
                page: %Page{number: 1, size: 20},
                member_id: "6f1d5c7a-8f0c-4a7b-9d3e-0a1b2c3d4e5f"
              }}
  end

  test "[RM_5_8] opens a wallet for the public id of a member" do
    wallet = %Wallet{public_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5"}

    expect(WalletOpenerMock, :open, fn "6f1d5c7a-8f0c-4a7b-9d3e-0a1b2c3d4e5f" -> {:ok, wallet} end)

    assert Ledger.open_wallet("6f1d5c7a-8f0c-4a7b-9d3e-0a1b2c3d4e5f") == {:ok, wallet}
  end

  test "[RM_5_8] lists the wallets of several members, with an empty list for a member without one" do
    with_wallet = "6f1d5c7a-8f0c-4a7b-9d3e-0a1b2c3d4e5f"
    without_wallet = "7a2e6d8b-9f1d-4b8c-8e4f-1b2c3d4e5f60"
    wallet = %Wallet{public_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5", member_id: with_wallet}

    expect(WalletListerMock, :list_by_members, fn [^with_wallet, ^without_wallet] ->
      %{with_wallet => [wallet]}
    end)

    assert Ledger.list_wallets_by_members([with_wallet, without_wallet]) ==
             %{with_wallet => [wallet], without_wallet => []}
  end

  describe "earn_points/1" do
    setup do
      %{
        attrs: %{
          wallet_id: "0B9E2D4C-1A2B-4C3D-8E9F-A0B1C2D3E4F5",
          currency: "DEMO",
          amount: 100,
          idempotency_key: "order-42"
        }
      }
    end

    test "[RM_6_8] earns through the configured store with the validated request", %{attrs: attrs} do
      transaction = %Transaction{type: :earn}

      expect(PointsEarnerMock, :earn, fn %MovementRequest{} = request ->
        assert request.wallet_id == "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5"
        assert request.amount == 100
        assert byte_size(request.request_fingerprint) == 32
        {:ok, transaction}
      end)

      assert Ledger.earn_points(attrs) == {:ok, transaction}
    end

    test "[RM_6_8] rejects an invalid request without reaching the store", %{attrs: attrs} do
      assert Ledger.earn_points(%{attrs | amount: 0}) ==
               {:error, {:invalid, %{amount: :not_positive}}}
    end

    test "[RM_6_8] returns wallet not found for a wallet id that is not a UUID, without a lookup",
         %{attrs: attrs} do
      assert Ledger.earn_points(%{attrs | wallet_id: "42"}) == {:error, :wallet_not_found}
    end

    test "[RM_6_8] passes on the store's errors", %{attrs: attrs} do
      expect(PointsEarnerMock, :earn, fn _request -> {:error, :idempotency_key_reused} end)

      assert Ledger.earn_points(attrs) == {:error, :idempotency_key_reused}
    end
  end

  describe "redeem_points/1" do
    setup do
      %{
        attrs: %{
          wallet_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5",
          currency: "DEMO",
          amount: 30,
          idempotency_key: "discount-7"
        }
      }
    end

    test "[RM_6_9] redeems through the configured store with the validated request",
         %{attrs: attrs} do
      transaction = %Transaction{type: :redeem}

      expect(PointsRedeemerMock, :redeem, fn %MovementRequest{type: :redeem, amount: 30} ->
        {:ok, transaction}
      end)

      assert Ledger.redeem_points(attrs) == {:ok, transaction}
    end

    test "[RM_6_9] rejects an invalid request or a wallet id that is not a UUID, without the store",
         %{attrs: attrs} do
      assert Ledger.redeem_points(%{attrs | amount: -1}) ==
               {:error, {:invalid, %{amount: :not_positive}}}

      assert Ledger.redeem_points(%{attrs | wallet_id: "42"}) == {:error, :wallet_not_found}
    end

    test "[RM_6_9] passes on an insufficient balance", %{attrs: attrs} do
      expect(PointsRedeemerMock, :redeem, fn _request -> {:error, :insufficient_balance} end)

      assert Ledger.redeem_points(attrs) == {:error, :insufficient_balance}
    end
  end

  describe "reverse_transaction/1" do
    setup do
      %{
        attrs: %{
          transaction_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5",
          reason: "refund",
          idempotency_key: "undo-42"
        }
      }
    end

    test "[RM_6_10] reverses through the configured store with the validated request",
         %{attrs: attrs} do
      reversal = %Transaction{type: :reversal}

      expect(TransactionReverserMock, :reverse, fn %ReversalRequest{reason: "refund"} ->
        {:ok, reversal}
      end)

      assert Ledger.reverse_transaction(attrs) == {:ok, reversal}
    end

    test "[RM_6_10] rejects an invalid request or a transaction id that is not a UUID",
         %{attrs: attrs} do
      assert Ledger.reverse_transaction(%{attrs | reason: nil}) ==
               {:error, {:invalid, %{reason: :required}}}

      assert Ledger.reverse_transaction(%{attrs | transaction_id: "42"}) ==
               {:error, :transaction_not_found}
    end

    test "[RM_6_10] passes on the store's errors", %{attrs: attrs} do
      expect(TransactionReverserMock, :reverse, fn _request -> {:error, :already_reversed} end)

      assert Ledger.reverse_transaction(attrs) == {:error, :already_reversed}
    end
  end

  test "[RM_6_12] reconciles through the configured store and returns its discrepancies" do
    discrepancy = %Discrepancy{kind: :balance_mismatch, expected: 0, actual: 5}
    expect(LedgerReconcilerMock, :reconcile, fn -> {:ok, [discrepancy]} end)

    assert Ledger.reconcile() == {:ok, [discrepancy]}
  end

  test "[RM_6_13] fetches a transaction through the configured store" do
    transaction = %Transaction{public_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5"}

    expect(
      TransactionFetcherMock,
      :fetch_transaction,
      fn "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5" ->
        {:ok, transaction}
      end
    )

    assert Ledger.fetch_transaction(transaction.public_id) == {:ok, transaction}
  end

  test "[RM_6_13] returns not found for a transaction id that is not a UUID, without a lookup" do
    assert Ledger.fetch_transaction("42") == {:error, :not_found}
  end

  test "[RM_6_14] lists a wallet's transactions through the configured store with the page" do
    wallet_id = "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5"

    expect(TransactionListerMock, :list_by_wallet, fn ^wallet_id, %Page{number: 2, size: 5} ->
      {:ok, %{entries: [], total: 5}}
    end)

    assert {:ok, %{entries: [], total: 5, page: %Page{number: 2}, wallet_id: ^wallet_id}} =
             Ledger.list_transactions(String.upcase(wallet_id), %{number: 2, size: 5})
  end

  test "[RM_6_14] rejects an invalid page or a wallet id that is not a UUID, without a lookup" do
    assert Ledger.list_transactions("42", %{}) == {:error, :not_found}

    assert Ledger.list_transactions("0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5", %{number: 0}) ==
             {:error, :invalid_page}
  end
end
