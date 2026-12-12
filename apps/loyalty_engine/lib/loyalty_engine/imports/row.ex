defmodule LoyaltyEngine.Imports.Row do
  @moduledoc """
  A line of an imported file (D68): a customer, or an operation on one, with
  the rest of its fields as data. It is `pending` until it is `applied`, or
  `failed` with a reason. An applied operation has its transaction.
  """

  use Ecto.Schema

  alias LoyaltyEngine.Imports.Import

  @type kind :: :customer | :operation
  @type status :: :pending | :applied | :failed

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          import_id: pos_integer() | nil,
          import: Import.t() | Ecto.Association.NotLoaded.t() | nil,
          line: pos_integer() | nil,
          record: kind() | nil,
          customer_reference: String.t() | nil,
          data: %{optional(atom() | String.t()) => term()} | nil,
          status: status(),
          reason: String.t() | nil,
          transaction_id: Ecto.UUID.t() | nil
        }

  @schema_prefix "imports"
  schema "rows" do
    belongs_to :import, Import
    field :line, :integer
    field :record, Ecto.Enum, values: [:customer, :operation]
    # Redacted, so a customer's data stays out of the logs of a crash.
    field :customer_reference, :string, redact: true
    field :data, :map, redact: true
    field :status, Ecto.Enum, values: [:pending, :applied, :failed], default: :pending
    field :reason, :string
    field :transaction_id, Ecto.UUID
  end
end
