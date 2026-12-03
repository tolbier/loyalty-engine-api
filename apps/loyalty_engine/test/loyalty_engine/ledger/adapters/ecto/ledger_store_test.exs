defmodule LoyaltyEngine.Ledger.Adapters.Ecto.LedgerStoreTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  import LoyaltyEngine.SqlConstraints

  alias LoyaltyEngine.Ledger.Adapters.Ecto.LedgerStore
  alias LoyaltyEngine.Ledger.Entry
  alias LoyaltyEngine.Ledger.MovementRequest
  alias LoyaltyEngine.Ledger.ReversalRequest
  alias LoyaltyEngine.Ledger.Transaction

  setup do
    member_id = insert_member!("ada@example.com")
    wallet_id = insert_wallet!(member_id)

    %{rows: [[public_id]]} =
      Repo.query!("SELECT public_id FROM wallets WHERE id = $1", [wallet_id])

    program_id = insert_program!("ACME")

    %{
      wallet: Ecto.UUID.load!(public_id),
      wallet_id: wallet_id,
      issuance: insert_system_account!(program_id, "issuance"),
      redemption: insert_system_account!(program_id, "redemption")
    }
  end

  defp request(ctx, overrides \\ %{}) do
    {:ok, request} =
      %{wallet_id: ctx.wallet, currency: "ACME", amount: 100, idempotency_key: "order-42"}
      |> Map.merge(overrides)
      |> then(&MovementRequest.validate(:earn, &1))

    request
  end

  defp redeem_request(ctx, overrides) do
    {:ok, request} =
      %{wallet_id: ctx.wallet, currency: "ACME", amount: 30, idempotency_key: "discount-7"}
      |> Map.merge(overrides)
      |> then(&MovementRequest.validate(:redeem, &1))

    request
  end

  defp member_balance(wallet_id) do
    %{rows: rows} = Repo.query!("SELECT balance FROM accounts WHERE wallet_id = $1", [wallet_id])
    rows
  end

  test "[RM_6_8] earns into a new member account with balanced entries", ctx do
    assert {:ok, %Transaction{type: :earn, idempotency_key: "order-42", entries: entries}} =
             LedgerStore.earn(request(ctx, %{external_reference: "receipt-7"}))

    %{rows: [[member_account]]} =
      Repo.query!("SELECT id FROM accounts WHERE wallet_id = $1", [ctx.wallet_id])

    assert Enum.sort(Enum.map(entries, &{&1.account_id, &1.amount})) ==
             Enum.sort([{ctx.issuance, -100}, {member_account, 100}])

    assert member_balance(ctx.wallet_id) == [[100]]
    assert count("transactions") == 1
    assert count("entries") == 2
    assert Repo.query!("SET CONSTRAINTS ALL IMMEDIATE").num_rows == 0
  end

  test "[RM_6_8] adds a later earn to the same member account", ctx do
    {:ok, _first} = LedgerStore.earn(request(ctx))
    {:ok, _second} = LedgerStore.earn(request(ctx, %{amount: 50, idempotency_key: "order-43"}))

    assert member_balance(ctx.wallet_id) == [[150]]
    assert count("transactions") == 2
  end

  test "[RM_6_8] earns in the demo program created by the migrations", ctx do
    assert {:ok, %Transaction{}} = LedgerStore.earn(request(ctx, %{currency: "DEMO"}))
    assert member_balance(ctx.wallet_id) == [[100]]
  end

  test "[RM_6_8] returns the original transaction for a retry, without earning twice", ctx do
    {:ok, original} = LedgerStore.earn(request(ctx))

    assert {:ok, retry} = LedgerStore.earn(request(ctx))
    assert retry.id == original.id
    assert [%Entry{}, %Entry{}] = retry.entries
    assert member_balance(ctx.wallet_id) == [[100]]
    assert count("transactions") == 1
    assert count("entries") == 2
  end

  test "[RM_6_8] rejects a key reused for another request, without changing anything", ctx do
    {:ok, _original} = LedgerStore.earn(request(ctx))

    assert LedgerStore.earn(request(ctx, %{amount: 50})) == {:error, :idempotency_key_reused}
    assert member_balance(ctx.wallet_id) == [[100]]
    assert count("transactions") == 1
  end

  test "[RM_6_8] rejects an unknown wallet or program, without storing anything", ctx do
    assert LedgerStore.earn(request(ctx, %{wallet_id: Ecto.UUID.generate()})) ==
             {:error, :wallet_not_found}

    assert LedgerStore.earn(request(ctx, %{currency: "NOPE"})) == {:error, :program_not_found}
    assert count("accounts WHERE kind = 'member'") == 0
    assert count("transactions") == 0
  end

  describe "redeem/1" do
    setup ctx do
      {:ok, _earn} = LedgerStore.earn(request(ctx))
      :ok
    end

    test "[RM_6_9] redeems from the member account into the redemption account", ctx do
      assert {:ok, %Transaction{type: :redeem, entries: entries}} =
               LedgerStore.redeem(redeem_request(ctx, %{}))

      assert Enum.map(entries, & &1.amount) |> Enum.sort() == [-30, 30]
      assert Enum.any?(entries, &(&1.account_id == ctx.redemption and &1.amount == 30))
      assert member_balance(ctx.wallet_id) == [[70]]
      assert Repo.query!("SET CONSTRAINTS ALL IMMEDIATE").num_rows == 0
    end

    test "[RM_6_9] redeems the whole balance down to zero", ctx do
      assert {:ok, _redeem} = LedgerStore.redeem(redeem_request(ctx, %{amount: 100}))
      assert member_balance(ctx.wallet_id) == [[0]]
    end

    test "[RM_6_9] rejects more points than the balance, recording nothing", ctx do
      assert LedgerStore.redeem(redeem_request(ctx, %{amount: 101})) ==
               {:error, :insufficient_balance}

      assert member_balance(ctx.wallet_id) == [[100]]
      assert count("transactions") == 1
      assert count("entries") == 2
    end

    test "[RM_6_9] rejects a redemption in a program without an account, opening none", ctx do
      program_id = insert_program!("BETA")
      insert_system_account!(program_id, "redemption")

      assert LedgerStore.redeem(redeem_request(ctx, %{currency: "BETA"})) ==
               {:error, :insufficient_balance}

      assert count("accounts WHERE kind = 'member'") == 1
    end

    test "[RM_6_9] returns the original redemption for a retry, without redeeming twice", ctx do
      {:ok, original} = LedgerStore.redeem(redeem_request(ctx, %{}))

      assert {:ok, %Transaction{id: id}} = LedgerStore.redeem(redeem_request(ctx, %{}))
      assert id == original.id
      assert member_balance(ctx.wallet_id) == [[70]]
    end

    test "[RM_6_9] rejects a key already used, even by an earn", ctx do
      assert LedgerStore.redeem(redeem_request(ctx, %{idempotency_key: "order-42"})) ==
               {:error, :idempotency_key_reused}

      assert member_balance(ctx.wallet_id) == [[100]]
    end

    test "[RM_6_9] rejects an unknown wallet or program", ctx do
      assert LedgerStore.redeem(redeem_request(ctx, %{wallet_id: Ecto.UUID.generate()})) ==
               {:error, :wallet_not_found}

      assert LedgerStore.redeem(redeem_request(ctx, %{currency: "NOPE"})) ==
               {:error, :program_not_found}
    end
  end

  describe "reverse/1" do
    setup ctx do
      {:ok, earn} = LedgerStore.earn(request(ctx))
      %{earn: earn}
    end

    defp reversal_request(transaction, overrides \\ %{}) do
      {:ok, request} =
        %{transaction_id: transaction.public_id, reason: "refund", idempotency_key: "undo-1"}
        |> Map.merge(overrides)
        |> ReversalRequest.validate()

      request
    end

    defp entry_amounts(transaction),
      do: transaction.entries |> Enum.map(&{&1.account_id, &1.amount}) |> Enum.sort()

    test "[RM_6_10] reverses an earn with the opposite entries, restoring the balance", ctx do
      assert {:ok, reversal} = LedgerStore.reverse(reversal_request(ctx.earn))

      assert %Transaction{type: :reversal, reason: "refund"} = reversal
      assert reversal.reverses_id == ctx.earn.id

      assert entry_amounts(reversal) ==
               ctx.earn |> entry_amounts() |> Enum.map(fn {id, amount} -> {id, -amount} end)

      assert member_balance(ctx.wallet_id) == [[0]]
      assert count("transactions") == 2
      assert Repo.query!("SET CONSTRAINTS ALL IMMEDIATE").num_rows == 0
    end

    test "[RM_6_10] reverses a redemption, giving the points back", ctx do
      {:ok, redemption} = LedgerStore.redeem(redeem_request(ctx, %{}))

      assert {:ok, _reversal} = LedgerStore.reverse(reversal_request(redemption))
      assert member_balance(ctx.wallet_id) == [[100]]
    end

    test "[RM_6_10] rejects reversing an earn whose points were spent, recording nothing", ctx do
      {:ok, _redemption} = LedgerStore.redeem(redeem_request(ctx, %{amount: 80}))

      assert LedgerStore.reverse(reversal_request(ctx.earn)) == {:error, :insufficient_balance}
      assert member_balance(ctx.wallet_id) == [[20]]
      assert count("transactions") == 2
    end

    test "[RM_6_10] reverses a transaction at most once", ctx do
      {:ok, _reversal} = LedgerStore.reverse(reversal_request(ctx.earn))

      assert LedgerStore.reverse(reversal_request(ctx.earn, %{idempotency_key: "undo-2"})) ==
               {:error, :already_reversed}

      assert member_balance(ctx.wallet_id) == [[0]]
    end

    test "[RM_6_10] returns the original reversal for a retry, without reversing twice", ctx do
      {:ok, reversal} = LedgerStore.reverse(reversal_request(ctx.earn))

      assert {:ok, %Transaction{id: id}} = LedgerStore.reverse(reversal_request(ctx.earn))
      assert id == reversal.id
      assert count("transactions") == 2
    end

    test "[RM_6_10] rejects reversing a reversal", ctx do
      {:ok, reversal} = LedgerStore.reverse(reversal_request(ctx.earn))

      assert LedgerStore.reverse(reversal_request(reversal, %{idempotency_key: "undo-2"})) ==
               {:error, :not_reversible}
    end

    test "[RM_6_10] rejects an unknown transaction or reason", ctx do
      unknown = %Transaction{public_id: Ecto.UUID.generate()}

      assert LedgerStore.reverse(reversal_request(unknown)) == {:error, :transaction_not_found}

      assert LedgerStore.reverse(reversal_request(ctx.earn, %{reason: "whim"})) ==
               {:error, :unknown_reason}

      assert count("transactions") == 1
    end
  end
end
