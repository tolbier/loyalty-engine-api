defmodule LoyaltyEngine.Ledger.Wallet do
  @moduledoc """
  The points wallet of a member. It is the context's entity and its Ecto schema.

  Its `accounts` hold its balances, one member account per program in which
  it has moved points (D24); the stores load them with their program.
  `member_id` is the public id of the member, owned by the `Members` context,
  without an Ecto association to its schema.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias LoyaltyEngine.Ledger.Account

  @typedoc "The public id of the member who owns the wallet."
  @type member_id :: Ecto.UUID.t()

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          public_id: Ecto.UUID.t() | nil,
          member_id: member_id() | nil,
          accounts: [Account.t()] | Ecto.Association.NotLoaded.t(),
          inserted_at: DateTime.t() | nil
        }

  @schema_prefix "ledger"
  schema "wallets" do
    field :public_id, Ecto.UUID, autogenerate: true
    field :member_id, Ecto.UUID
    has_many :accounts, Account, preload_order: [asc: :id]

    timestamps(type: :utc_datetime_usec, updated_at: false)
  end

  @doc "Changeset that opens the wallet of a member, with the unique member index."
  @spec open_changeset(member_id()) :: Ecto.Changeset.t()
  def open_changeset(member_id) do
    %__MODULE__{member_id: member_id}
    |> change()
    |> unique_constraint(:member_id)
  end
end
