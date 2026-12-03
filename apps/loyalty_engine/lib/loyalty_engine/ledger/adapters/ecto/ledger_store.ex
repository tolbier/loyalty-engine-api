defmodule LoyaltyEngine.Ledger.Adapters.Ecto.LedgerStore do
  @moduledoc """
  Ecto store of the ledger's movements, which implements the `PointsEarner`
  and `PointsRedeemer` ports. It is the only writer of member balances (D27).

  Each operation runs in one database transaction. It opens the member's
  account in the program when it does not exist, then inserts the transaction
  row, with `ON CONFLICT DO NOTHING` on the idempotency key, so a concurrent
  request with the same key waits for the first one and then finds it (D28).
  Only a newly inserted transaction gets its entries and changes the member
  balance: a credit for an earn, and for a redemption a conditional debit that
  rolls everything back when the balance does not cover it (D27). The database
  checks at commit that the entries sum to zero.
  """

  @behaviour LoyaltyEngine.Ledger.Ports.PointsEarner
  @behaviour LoyaltyEngine.Ledger.Ports.PointsRedeemer

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Ledger.Account
  alias LoyaltyEngine.Ledger.MovementRequest
  alias LoyaltyEngine.Ledger.Ports.PointsEarner
  alias LoyaltyEngine.Ledger.Ports.PointsRedeemer
  alias LoyaltyEngine.Ledger.Program
  alias LoyaltyEngine.Ledger.Transaction
  alias LoyaltyEngine.Ledger.Wallet

  @impl true
  @spec earn(MovementRequest.t()) :: {:ok, Transaction.t()} | {:error, PointsEarner.error()}
  def earn(%MovementRequest{type: :earn} = request), do: move(request, :issuance)

  @impl true
  @spec redeem(MovementRequest.t()) ::
          {:ok, Transaction.t()} | {:error, PointsRedeemer.error()}
  def redeem(%MovementRequest{type: :redeem} = request), do: move(request, :redemption)

  # An earn moves points from the system account into the member account; a
  # redemption, from the member account into the system account.
  defp move(request, system_kind) do
    Repo.transact(fn ->
      with {:ok, wallet_id} <- wallet_id(request.wallet_id),
           {:ok, program_id, system_account_id} <-
             program_with_account(request.currency, system_kind) do
        record_movement(request, wallet_id, program_id, system_account_id)
      end
    end)
  end

  defp record_movement(request, wallet_id, program_id, system_account_id) do
    member_account_id = open_member_account(wallet_id, program_id)

    request
    |> movement_changeset(system_account_id, member_account_id)
    |> record(fn -> change_balance(request, member_account_id) end)
  end

  defp wallet_id(public_id) do
    case Repo.one(from w in Wallet, where: w.public_id == ^public_id, select: w.id) do
      nil -> {:error, :wallet_not_found}
      id -> {:ok, id}
    end
  end

  # A program has its system accounts from its creation; one without the
  # account an operation needs is a broken setup, so it raises.
  defp program_with_account(currency, kind) do
    query =
      from p in Program,
        where: p.currency == ^currency,
        left_join: a in Account,
        on: a.program_id == p.id and a.kind == ^kind,
        select: {p.id, a.id}

    case Repo.one(query) do
      nil -> {:error, :program_not_found}
      {program_id, account_id} when is_integer(account_id) -> {:ok, program_id, account_id}
    end
  end

  # Opens the account on the member's first movement in the program; a failed
  # movement rolls the opening back. A concurrent opening waits on the unique
  # index and then reuses the row.
  defp open_member_account(wallet_id, program_id) do
    Repo.insert!(
      %Account{kind: :member, wallet_id: wallet_id, program_id: program_id, balance: 0},
      on_conflict: :nothing,
      conflict_target: {:unsafe_fragment, "(wallet_id, program_id) WHERE wallet_id IS NOT NULL"}
    )

    Repo.one!(
      from a in Account,
        where: a.wallet_id == ^wallet_id and a.program_id == ^program_id,
        select: a.id
    )
  end

  defp movement_changeset(request, system_account_id, member_account_id) do
    member_amount = member_amount(request)

    Transaction.record_changeset(%{
      type: request.type,
      external_reference: request.external_reference,
      idempotency_key: request.idempotency_key,
      request_fingerprint: request.request_fingerprint,
      entries: [
        %{account_id: system_account_id, currency: request.currency, amount: -member_amount},
        %{account_id: member_account_id, currency: request.currency, amount: member_amount}
      ]
    })
  end

  defp member_amount(%MovementRequest{type: :earn, amount: amount}), do: amount
  defp member_amount(%MovementRequest{type: :redeem, amount: amount}), do: -amount

  # Inserts the transaction, its entries, and the balance change, or returns
  # the transaction already recorded under the key. The domain validated the
  # request, so an invalid changeset is a bug and raises.
  defp record(changeset, change_balance) do
    entries = Ecto.Changeset.get_assoc(changeset, :entries)

    inserted =
      changeset
      |> Ecto.Changeset.delete_change(:entries)
      |> Repo.insert!(on_conflict: :nothing, conflict_target: :idempotency_key)

    case inserted do
      %Transaction{id: nil} -> recorded(changeset)
      %Transaction{} = transaction -> record_entries(transaction, entries, change_balance)
    end
  end

  defp record_entries(transaction, entries, change_balance) do
    entries =
      Enum.map(
        entries,
        &Repo.insert!(Ecto.Changeset.put_change(&1, :transaction_id, transaction.id))
      )

    with :ok <- change_balance.(), do: {:ok, %{transaction | entries: entries}}
  end

  defp recorded(changeset) do
    key = Ecto.Changeset.get_field(changeset, :idempotency_key)
    transaction = Transaction |> Repo.get_by!(idempotency_key: key) |> Repo.preload(:entries)

    if transaction.request_fingerprint ==
         Ecto.Changeset.get_field(changeset, :request_fingerprint) do
      {:ok, transaction}
    else
      {:error, :idempotency_key_reused}
    end
  end

  defp change_balance(%MovementRequest{type: :earn, amount: amount}, account_id) do
    {1, _} = update_balance(from(a in Account, where: a.id == ^account_id), amount)
    :ok
  end

  # One conditional update checks and applies the debit, and locks the row
  # until the commit, so concurrent debits never overdraw it (D27).
  defp change_balance(%MovementRequest{type: :redeem, amount: amount}, account_id) do
    query = from a in Account, where: a.id == ^account_id and a.balance >= ^amount

    case update_balance(query, -amount) do
      {1, _} -> :ok
      {0, _} -> {:error, :insufficient_balance}
    end
  end

  defp update_balance(query, amount) do
    Repo.update_all(query, inc: [balance: amount], set: [updated_at: DateTime.utc_now()])
  end
end
