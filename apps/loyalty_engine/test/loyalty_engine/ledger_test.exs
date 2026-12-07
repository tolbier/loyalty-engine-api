defmodule LoyaltyEngine.LedgerTest do
  use ExUnit.Case, async: true

  @moduletag :unit

  # A partner's public id; the doubles check that each operation passes it on.
  @partner "4c2a1f1e-3b5d-4e6f-8a9b-0c1d2e3f4a5b"

  import Mox

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Ledger
  alias LoyaltyEngine.Ledger.ActivitySummarizerMock
  alias LoyaltyEngine.Ledger.Discrepancy
  alias LoyaltyEngine.Ledger.LedgerOverviewMock
  alias LoyaltyEngine.Ledger.LedgerReconcilerMock
  alias LoyaltyEngine.Ledger.MovementRequest
  alias LoyaltyEngine.Ledger.PointsMoverMock
  alias LoyaltyEngine.Ledger.Program
  alias LoyaltyEngine.Ledger.ProgramCreatorMock
  alias LoyaltyEngine.Ledger.ProgramDirectoryMock
  alias LoyaltyEngine.Ledger.ReversalRequest
  alias LoyaltyEngine.Ledger.Transaction
  alias LoyaltyEngine.Ledger.TransactionHistoryMock
  alias LoyaltyEngine.Ledger.Wallet
  alias LoyaltyEngine.Ledger.WalletDirectoryMock
  alias LoyaltyEngine.Ledger.WalletOpenerMock

  setup :verify_on_exit!

  test "[RM_5_6] returns not found for a wallet id that is not a UUID, without a lookup" do
    assert Ledger.fetch_wallet(@partner, "42") == {:error, :not_found}
  end

  test "[RM_5_6] returns not found for a member id that is not a UUID, without a lookup" do
    assert Ledger.list_wallets(@partner, "42", %{}) == {:error, :not_found}
  end

  test "[RM_5_6] rejects an invalid page without listing wallets" do
    assert Ledger.list_wallets(@partner, "6f1d5c7a-8f0c-4a7b-9d3e-0a1b2c3d4e5f", %{number: 0}) ==
             {:error, :invalid_page}
  end

  test "[RM_5_8] fetches a wallet by public id through the configured store" do
    wallet = %Wallet{public_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5"}

    expect(WalletDirectoryMock, :fetch, fn @partner, "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5" ->
      {:ok, wallet}
    end)

    assert Ledger.fetch_wallet(@partner, wallet.public_id) == {:ok, wallet}
  end

  test "[RM_5_8] lists the wallets of a member one page at a time" do
    wallet = %Wallet{public_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5"}

    expect(WalletDirectoryMock, :list_wallets_by_member, fn @partner,
                                                            "6f1d5c7a-8f0c-4a7b-9d3e-0a1b2c3d4e5f",
                                                            %Page{number: 1, size: 20} ->
      %{entries: [wallet], total: 1}
    end)

    assert Ledger.list_wallets(@partner, "6F1D5C7A-8F0C-4A7B-9D3E-0A1B2C3D4E5F", %{}) ==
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

    expect(WalletDirectoryMock, :list_wallets_by_members, fn @partner,
                                                             [^with_wallet, ^without_wallet] ->
      %{with_wallet => [wallet]}
    end)

    assert Ledger.list_wallets_by_members(@partner, [with_wallet, without_wallet]) ==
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

      expect(PointsMoverMock, :earn, fn @partner, %MovementRequest{} = request ->
        assert request.wallet_id == "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5"
        assert request.amount == 100
        assert byte_size(request.request_fingerprint) == 32
        {:ok, transaction}
      end)

      assert Ledger.earn_points(@partner, attrs) == {:ok, transaction}
    end

    test "[RM_6_8] rejects an invalid request without reaching the store", %{attrs: attrs} do
      assert Ledger.earn_points(@partner, %{attrs | amount: 0}) ==
               {:error, {:invalid, %{amount: :not_positive}}}
    end

    test "[RM_6_8] returns wallet not found for a wallet id that is not a UUID, without a lookup",
         %{attrs: attrs} do
      assert Ledger.earn_points(@partner, %{attrs | wallet_id: "42"}) ==
               {:error, :wallet_not_found}
    end

    test "[RM_6_8] passes on the store's errors", %{attrs: attrs} do
      expect(PointsMoverMock, :earn, fn @partner, _request ->
        {:error, :idempotency_key_reused}
      end)

      assert Ledger.earn_points(@partner, attrs) == {:error, :idempotency_key_reused}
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

      expect(PointsMoverMock, :redeem, fn @partner, %MovementRequest{type: :redeem, amount: 30} ->
        {:ok, transaction}
      end)

      assert Ledger.redeem_points(@partner, attrs) == {:ok, transaction}
    end

    test "[RM_6_9] rejects an invalid request or a wallet id that is not a UUID, without the store",
         %{attrs: attrs} do
      assert Ledger.redeem_points(@partner, %{attrs | amount: -1}) ==
               {:error, {:invalid, %{amount: :not_positive}}}

      assert Ledger.redeem_points(@partner, %{attrs | wallet_id: "42"}) ==
               {:error, :wallet_not_found}
    end

    test "[RM_6_9] passes on an insufficient balance", %{attrs: attrs} do
      expect(PointsMoverMock, :redeem, fn @partner, _request ->
        {:error, :insufficient_balance}
      end)

      assert Ledger.redeem_points(@partner, attrs) == {:error, :insufficient_balance}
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

      expect(PointsMoverMock, :reverse, fn @partner, %ReversalRequest{reason: "refund"} ->
        {:ok, reversal}
      end)

      assert Ledger.reverse_transaction(@partner, attrs) == {:ok, reversal}
    end

    test "[RM_6_10] rejects an invalid request or a transaction id that is not a UUID",
         %{attrs: attrs} do
      assert Ledger.reverse_transaction(@partner, %{attrs | reason: nil}) ==
               {:error, {:invalid, %{reason: :required}}}

      assert Ledger.reverse_transaction(@partner, %{attrs | transaction_id: "42"}) ==
               {:error, :transaction_not_found}
    end

    test "[RM_6_10] passes on the store's errors", %{attrs: attrs} do
      expect(PointsMoverMock, :reverse, fn @partner, _request ->
        {:error, :already_reversed}
      end)

      assert Ledger.reverse_transaction(@partner, attrs) == {:error, :already_reversed}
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
      TransactionHistoryMock,
      :fetch_transaction,
      fn @partner, "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5" ->
        {:ok, transaction}
      end
    )

    assert Ledger.fetch_transaction(@partner, transaction.public_id) == {:ok, transaction}
  end

  test "[RM_6_13] returns not found for a transaction id that is not a UUID, without a lookup" do
    assert Ledger.fetch_transaction(@partner, "42") == {:error, :not_found}
  end

  test "[RM_6_14] lists a wallet's transactions through the configured store with the page" do
    wallet_id = "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5"

    expect(TransactionHistoryMock, :list_transactions, fn @partner,
                                                          ^wallet_id,
                                                          %Page{number: 2, size: 5} ->
      {:ok, %{entries: [], total: 5}}
    end)

    assert {:ok, %{entries: [], total: 5, page: %Page{number: 2}, wallet_id: ^wallet_id}} =
             Ledger.list_transactions(@partner, String.upcase(wallet_id), %{number: 2, size: 5})
  end

  test "[RM_6_14] rejects an invalid page or a wallet id that is not a UUID, without a lookup" do
    assert Ledger.list_transactions(@partner, "42", %{}) == {:error, :not_found}

    assert Ledger.list_transactions(@partner, "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5", %{number: 0}) ==
             {:error, :invalid_page}
  end

  describe "programs" do
    test "[RM_7_6] creates a program of the partner through the configured store" do
      expect(ProgramCreatorMock, :create, fn %Ecto.Changeset{valid?: true} = changeset ->
        {:ok, Ecto.Changeset.apply_changes(changeset)}
      end)

      assert {:ok, %Program{partner_id: @partner, name: "Acme Points", currency: "ACME"}} =
               Ledger.create_program(@partner, %{name: " Acme Points ", currency: "ACME"})
    end

    test "[RM_7_6] rejects an invalid program or partner id without reaching the store" do
      assert Ledger.create_program(@partner, %{name: "", currency: "acme"}) ==
               {:error, {:invalid, %{name: :required, currency: :invalid_format}}}

      assert Ledger.create_program("42", %{name: "Acme", currency: "ACME"}) ==
               {:error, :partner_not_found}
    end

    test "[RM_7_6] passes on a taken currency" do
      expect(ProgramCreatorMock, :create, fn _changeset -> {:error, :currency_taken} end)

      assert Ledger.create_program(@partner, %{name: "Acme", currency: "DEMO"}) ==
               {:error, :currency_taken}
    end

    test "[RM_7_6] lists the partner's programs one page at a time" do
      program = %Program{partner_id: @partner, currency: "ACME"}

      expect(ProgramDirectoryMock, :list_by_partner, fn @partner, %Page{number: 2, size: 5} ->
        %{entries: [program], total: 6}
      end)

      assert Ledger.list_programs(@partner, %{number: 2, size: 5}) ==
               {:ok, %{entries: [program], total: 6, page: %Page{number: 2, size: 5}}}

      assert Ledger.list_programs(@partner, %{number: 0}) == {:error, :invalid_page}
    end
  end

  describe "the operator's views of the ledger" do
    test "[RM_7_10] lists the programs of partners, [] for one without any" do
      [acme, empty] = [Ecto.UUID.generate(), Ecto.UUID.generate()]
      program = %Program{currency: "ACME"}

      expect(LedgerOverviewMock, :list_programs_by_partners, fn [^acme, ^empty] ->
        %{acme => [program]}
      end)

      assert Ledger.list_programs_by_partners([acme, empty]) == %{acme => [program], empty => []}
    end

    test "[RM_7_10] lists the wallets of members in every program, [] for one without any" do
      [ada, lin] = [Ecto.UUID.generate(), Ecto.UUID.generate()]
      wallet = %Wallet{member_id: ada, accounts: []}

      expect(LedgerOverviewMock, :list_wallets_by_members, fn [
                                                                ^ada,
                                                                ^lin
                                                              ] ->
        %{ada => [wallet]}
      end)

      assert Ledger.list_wallets_in_every_program([ada, lin]) == %{ada => [wallet], lin => []}
    end
  end

  test "[RM_7_11] summarizes the partner's activity with its 10 latest transactions" do
    partner = Ecto.UUID.generate()
    totals = [%{program: %Program{currency: "ACME"}, earned: 40, redeemed: 30, outstanding: 10}]
    transaction = %Transaction{type: :earn}
    expect(ActivitySummarizerMock, :totals_by_program, fn ^partner -> totals end)
    expect(ActivitySummarizerMock, :latest_transactions, fn ^partner, 10 -> [transaction] end)

    assert Ledger.summarize_activity(partner) == %{
             programs: totals,
             latest_transactions: [transaction]
           }
  end

  describe "the actor" do
    @user "11111111-2222-4333-8444-555555555555"
    @key "66666666-7777-4888-8999-aaaaaaaaaaaa"

    test "[RM_7_17] an earn and a redemption record the user who moved the points" do
      attrs = %{
        wallet_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5",
        currency: "ACME",
        amount: 30,
        idempotency_key: "order-1"
      }

      expect(PointsMoverMock, :earn, fn @partner,
                                        %MovementRequest{
                                          acted_by_user_id: @user,
                                          acted_by_api_key_id: nil
                                        } ->
        {:ok, %Transaction{}}
      end)

      expect(PointsMoverMock, :redeem, fn @partner, %MovementRequest{acted_by_api_key_id: @key} ->
        {:ok, %Transaction{}}
      end)

      assert {:ok, _earn} = Ledger.earn_points(@partner, attrs, {:user, @user})
      assert {:ok, _redeem} = Ledger.redeem_points(@partner, attrs, {:api_key, @key})
    end

    test "[RM_7_17] a reversal records the API key that reversed it" do
      attrs = %{
        transaction_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5",
        reason: "refund",
        idempotency_key: "undo-1"
      }

      expect(PointsMoverMock, :reverse, fn @partner,
                                           %ReversalRequest{
                                             acted_by_user_id: nil,
                                             acted_by_api_key_id: @key
                                           } ->
        {:ok, %Transaction{}}
      end)

      assert {:ok, _reversal} = Ledger.reverse_transaction(@partner, attrs, {:api_key, @key})
    end
  end

  test "[RM_7_18] sums the points of every program of the platform" do
    totals = [%{program: %Program{currency: "ACME"}, earned: 40, redeemed: 30, outstanding: 10}]
    expect(LedgerOverviewMock, :platform_totals, fn -> totals end)

    assert Ledger.summarize_platform() == totals
  end

  test "[RM_7_26] lists the partner's transactions through the configured store with the page" do
    expect(TransactionHistoryMock, :list_partner_transactions, fn @partner,
                                                                  %Page{number: 2, size: 5} ->
      {:ok, %{entries: [], total: 5}}
    end)

    assert {:ok, %{entries: [], total: 5, page: %Page{number: 2, size: 5}}} =
             Ledger.list_partner_transactions(@partner, %{number: 2, size: 5})
  end

  test "[RM_7_26] rejects an invalid page of the partner's transactions without a lookup" do
    assert Ledger.list_partner_transactions(@partner, %{number: 0}) == {:error, :invalid_page}
  end
end
