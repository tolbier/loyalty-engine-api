defmodule LoyaltyEngine.Ledger.Adapters.Ecto.LedgerStore do
  @moduledoc """
  Ecto store of the ledger's movements, which implements the `PointsEarner`
  port. It is the only writer of member balances (D27).

  Each operation runs in one database transaction. It inserts the transaction
  row first, with `ON CONFLICT DO NOTHING` on the idempotency key, so a
  concurrent request with the same key waits for the first one and then finds
  it (D28). The database checks at commit that the entries sum to zero.
  """

  @behaviour LoyaltyEngine.Ledger.Ports.PointsEarner

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Ledger.Account
  alias LoyaltyEngine.Ledger.EarnRequest
  alias LoyaltyEngine.Ledger.Ports.PointsEarner
  alias LoyaltyEngine.Ledger.Program
  alias LoyaltyEngine.Ledger.Transaction
  alias LoyaltyEngine.Ledger.Wallet

  @impl true
  @spec earn(EarnRequest.t()) :: {:ok, Transaction.t()} | {:error, PointsEarner.error()}
  def earn(%EarnRequest{} = request) do
    Repo.transact(fn ->
      with {:ok, wallet_id} <- wallet_id(request.wallet_id),
           {:ok, program_id, issuance_id} <- program_with_issuance(request.currency) do
        record_earn(request, wallet_id, program_id, issuance_id)
      end
    end)
  end

  defp record_earn(request, wallet_id, program_id, issuance_id) do
    member_account_id = open_member_account(wallet_id, program_id)

    request
    |> earn_changeset(issuance_id, member_account_id)
    |> record(fn -> credit(member_account_id, request.amount) end)
  end

  defp wallet_id(public_id) do
    case Repo.one(from w in Wallet, where: w.public_id == ^public_id, select: w.id) do
      nil -> {:error, :wallet_not_found}
      id -> {:ok, id}
    end
  end

  # A program has an issuance account from its creation; one without it is a
  # broken setup, so it raises.
  defp program_with_issuance(currency) do
    query =
      from p in Program,
        where: p.currency == ^currency,
        left_join: a in Account,
        on: a.program_id == p.id and a.kind == :issuance,
        select: {p.id, a.id}

    case Repo.one(query) do
      nil -> {:error, :program_not_found}
      {program_id, issuance_id} when is_integer(issuance_id) -> {:ok, program_id, issuance_id}
    end
  end

  # Opens the account on the member's first movement in the program. A
  # concurrent opening waits on the unique index and then reuses the row.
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

  defp earn_changeset(request, issuance_id, member_account_id) do
    Transaction.record_changeset(%{
      type: :earn,
      external_reference: request.external_reference,
      idempotency_key: request.idempotency_key,
      request_fingerprint: request.request_fingerprint,
      entries: [
        %{account_id: issuance_id, currency: request.currency, amount: -request.amount},
        %{account_id: member_account_id, currency: request.currency, amount: request.amount}
      ]
    })
  end

  # Inserts the transaction, its entries, and the balance updates, or returns
  # the transaction already recorded under the key. The domain validated the
  # request, so an invalid changeset is a bug and raises.
  defp record(changeset, update_balances) do
    entries = Ecto.Changeset.get_assoc(changeset, :entries)

    inserted =
      changeset
      |> Ecto.Changeset.delete_change(:entries)
      |> Repo.insert!(on_conflict: :nothing, conflict_target: :idempotency_key)

    case inserted do
      %Transaction{id: nil} ->
        recorded(changeset)

      %Transaction{id: id} = transaction ->
        entries =
          Enum.map(entries, &Repo.insert!(Ecto.Changeset.put_change(&1, :transaction_id, id)))

        update_balances.()
        {:ok, %{transaction | entries: entries}}
    end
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

  defp credit(account_id, amount) do
    {1, _} =
      Repo.update_all(from(a in Account, where: a.id == ^account_id),
        inc: [balance: amount],
        set: [updated_at: DateTime.utc_now()]
      )

    :ok
  end
end
