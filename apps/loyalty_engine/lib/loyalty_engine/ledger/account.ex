defmodule LoyaltyEngine.Ledger.Account do
  @moduledoc """
  A ledger account: a balance in one program's currency (D24).

  A `:member` account belongs to a wallet and keeps a projected, non-negative
  `balance`. A system account, `:issuance`, `:redemption`, or `:expiration`,
  has no wallet and no stored balance: its balance is the sum of its entries
  (D27).
  """

  use Ecto.Schema

  alias LoyaltyEngine.Ledger.Program
  alias LoyaltyEngine.Ledger.Wallet

  @type kind :: :member | :issuance | :redemption | :expiration

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          public_id: Ecto.UUID.t() | nil,
          kind: kind() | nil,
          program_id: pos_integer() | nil,
          program: Program.t() | Ecto.Association.NotLoaded.t(),
          wallet_id: pos_integer() | nil,
          wallet: Wallet.t() | Ecto.Association.NotLoaded.t() | nil,
          balance: non_neg_integer() | nil,
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  @schema_prefix "ledger"
  schema "accounts" do
    field :public_id, Ecto.UUID, autogenerate: true
    field :kind, Ecto.Enum, values: [:member, :issuance, :redemption, :expiration]
    belongs_to :program, Program
    belongs_to :wallet, Wallet
    field :balance, :integer

    timestamps(type: :utc_datetime_usec)
  end
end
