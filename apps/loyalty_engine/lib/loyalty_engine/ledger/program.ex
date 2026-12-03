defmodule LoyaltyEngine.Ledger.Program do
  @moduledoc """
  A loyalty program and its currency of points (D24). Its accounts hold
  balances in that currency. Section 6 runs with one demo program, created by a
  migration; section 7 gives programs to partners.
  """

  use Ecto.Schema

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          public_id: Ecto.UUID.t() | nil,
          name: String.t() | nil,
          currency: String.t() | nil,
          inserted_at: DateTime.t() | nil
        }

  schema "programs" do
    field :public_id, Ecto.UUID, autogenerate: true
    field :name, :string
    field :currency, :string

    timestamps(type: :utc_datetime_usec, updated_at: false)
  end
end
