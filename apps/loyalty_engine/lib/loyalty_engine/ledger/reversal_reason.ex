defmodule LoyaltyEngine.Ledger.ReversalReason do
  @moduledoc """
  A reason a reversal can give, from the `reversal_reasons` catalog (D32),
  such as `refund` or `correction`. Reasons are added by migrations and never
  renamed or deleted, because transactions refer to them forever.
  """

  use Ecto.Schema

  @type t :: %__MODULE__{
          code: String.t() | nil,
          name: String.t() | nil,
          inserted_at: DateTime.t() | nil
        }

  @primary_key {:code, :string, autogenerate: false}
  @schema_prefix "ledger"
  schema "reversal_reasons" do
    field :name, :string

    timestamps(type: :utc_datetime_usec, updated_at: false)
  end
end
