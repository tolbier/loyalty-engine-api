defmodule LoyaltyEngine.Ledger.DoubleEntry do
  @moduledoc """
  The double-entry rules of the ledger's movements, as pure functions (D27,
  D32): which entries a transaction records and how it changes the member
  balances. Every transaction's entries sum to zero, and only member accounts
  store a balance. `LedgerStore` persists what they return, in one database
  transaction, and locks the balances it changes.
  """

  alias LoyaltyEngine.Ledger.Account
  alias LoyaltyEngine.Ledger.MovementRequest
  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "An entry to record: an account, its program's currency, and a signed amount."
  @type entry :: %{account_id: pos_integer(), currency: String.t(), amount: integer()}

  @typedoc "A change of a member account's balance: its id and a signed amount."
  @type balance_change :: {pos_integer(), integer()}

  @doc """
  The entries and the balance change of a movement: an earn moves its amount
  from the program's issuance account into the member account, and a
  redemption from the member account into the redemption account.
  """
  @spec movement(MovementRequest.t(), pos_integer(), pos_integer()) ::
          {[entry()], [balance_change()]}
  def movement(%MovementRequest{} = request, system_account_id, member_account_id) do
    member_amount = member_amount(request)

    entries = [
      %{account_id: system_account_id, currency: request.currency, amount: -member_amount},
      %{account_id: member_account_id, currency: request.currency, amount: member_amount}
    ]

    {entries, [{member_account_id, member_amount}]}
  end

  @doc """
  The entries and the balance changes of a reversal: the original's entries
  with opposite signs, and the opposite change of each member balance. The
  original's entries have their account and its program loaded.
  """
  @spec reversal(Transaction.t()) :: {[entry()], [balance_change()]}
  def reversal(%Transaction{entries: original_entries}) do
    entries =
      for entry <- original_entries do
        %{
          account_id: entry.account_id,
          currency: entry.account.program.currency,
          amount: -entry.amount
        }
      end

    balance_changes =
      for %{account: %Account{kind: :member}} = entry <- original_entries,
          do: {entry.account_id, -entry.amount}

    {entries, balance_changes}
  end

  defp member_amount(%MovementRequest{type: :earn, amount: amount}), do: amount
  defp member_amount(%MovementRequest{type: :redeem, amount: amount}), do: -amount
end
