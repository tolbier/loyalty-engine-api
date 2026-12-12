defmodule LoyaltyEngine.Ledger.Entry do
  @moduledoc """
  A signed amount moved into or out of one account by a transaction (D24).
  Entries are immutable.

  `currency` is virtual: an entry's currency is its account's program currency,
  which the caller provides so the transaction can check that its entries sum
  to zero per currency before writing them.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias LoyaltyEngine.Ledger.Account
  alias LoyaltyEngine.Ledger.Transaction

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          transaction_id: pos_integer() | nil,
          transaction: Transaction.t() | Ecto.Association.NotLoaded.t(),
          account_id: pos_integer() | nil,
          account: Account.t() | Ecto.Association.NotLoaded.t(),
          amount: integer() | nil,
          currency: String.t() | nil,
          inserted_at: DateTime.t() | nil
        }

  @schema_prefix "ledger"
  schema "entries" do
    belongs_to :transaction, Transaction
    belongs_to :account, Account
    field :amount, :integer
    field :currency, :string, virtual: true

    timestamps(type: :utc_datetime_usec, updated_at: false)
  end

  @doc "Changeset of an entry recorded with its transaction."
  @spec record_changeset(t(), map()) :: Ecto.Changeset.t()
  def record_changeset(entry, attrs) do
    entry
    |> cast(attrs, [:account_id, :amount, :currency])
    |> validate_required([:account_id, :amount, :currency])
    |> validate_number(:amount, not_equal_to: 0)
    |> check_constraint(:amount, name: :entries_amount_not_zero)
    |> foreign_key_constraint(:account_id)
  end
end
