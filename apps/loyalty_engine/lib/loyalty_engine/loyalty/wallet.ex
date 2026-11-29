defmodule LoyaltyEngine.Loyalty.Wallet do
  @moduledoc """
  The points wallet of a member. It is the context's entity and its Ecto schema.

  `balance` is virtual: it is `0` until the ledger of section 6 records
  movements. `member_id` is the public id of the member, owned by the
  `Accounts` context, without an Ecto association to its schema.
  """

  use Ecto.Schema

  import Ecto.Changeset

  @typedoc "The public id of the member who owns the wallet."
  @type member_id :: Ecto.UUID.t()

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          public_id: Ecto.UUID.t() | nil,
          member_id: member_id() | nil,
          balance: non_neg_integer(),
          inserted_at: DateTime.t() | nil
        }

  schema "wallets" do
    field :public_id, Ecto.UUID, autogenerate: true
    field :member_id, Ecto.UUID
    field :balance, :integer, virtual: true, default: 0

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
