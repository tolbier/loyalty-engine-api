defmodule LoyaltyEngine.Ledger.MemberMovement do
  @moduledoc """
  A transaction as the members whose points it moved see it (D67): the points
  it moved for them, signed, and the program, without the other accounts of
  its entries.
  """

  alias LoyaltyEngine.Ledger.Program
  alias LoyaltyEngine.Ledger.Transaction
  alias LoyaltyEngine.Ledger.Wallet

  @typedoc "`public_id` is the transaction's; `amount` is positive in and negative out."
  @type t :: %__MODULE__{
          public_id: Ecto.UUID.t(),
          type: Transaction.type(),
          amount: integer(),
          program: Program.t(),
          reason: String.t() | nil,
          inserted_at: DateTime.t()
        }

  @enforce_keys [:public_id, :type, :amount, :program, :reason, :inserted_at]
  defstruct @enforce_keys

  @doc """
  The movement of a transaction for the members with the public ids. The
  transaction has at least one entry in their accounts, and its entries are
  loaded with their account, its program, and its wallet.
  """
  @spec new(Transaction.t(), [Wallet.member_id()]) :: t()
  def new(%Transaction{} = transaction, member_ids) do
    [%{account: account} | _rest] = own = Enum.filter(transaction.entries, &own?(&1, member_ids))

    %__MODULE__{
      public_id: transaction.public_id,
      type: transaction.type,
      amount: own |> Enum.map(& &1.amount) |> Enum.sum(),
      program: account.program,
      reason: transaction.reason,
      inserted_at: transaction.inserted_at
    }
  end

  # A system account has no wallet.
  defp own?(%{account: %{wallet: nil}}, _member_ids), do: false
  defp own?(%{account: %{wallet: wallet}}, member_ids), do: wallet.member_id in member_ids
end
