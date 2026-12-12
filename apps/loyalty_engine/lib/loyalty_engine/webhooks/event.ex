defmodule LoyaltyEngine.Webhooks.Event do
  @moduledoc """
  The notification to a partner of one of its movements (D62), or of the end
  of one of its imports (D68), of which it has the public id. Its own,
  `evt_…`, is sent as `webhook-id` in every attempt, so the partner drops a
  duplicate. Its payload is built once and every attempt sends the same bytes.
  It is `pending` until an attempt is answered with a `2xx`, then
  `delivered`, or `failed` after its last attempt.
  """

  use Ecto.Schema

  alias LoyaltyEngine.Webhooks.Attempt

  @type type ::
          :"transaction.earned"
          | :"transaction.redeemed"
          | :"transaction.reversed"
          | :"import.completed"
  @type status :: :pending | :delivered | :failed

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          public_id: String.t() | nil,
          partner_id: Ecto.UUID.t() | nil,
          transaction_id: Ecto.UUID.t() | nil,
          import_id: Ecto.UUID.t() | nil,
          type: type() | nil,
          payload: binary() | nil,
          status: status(),
          attempts: [Attempt.t()] | Ecto.Association.NotLoaded.t(),
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  @schema_prefix "webhooks"
  schema "events" do
    field :public_id, :string
    field :partner_id, Ecto.UUID
    field :transaction_id, Ecto.UUID
    field :import_id, Ecto.UUID

    field :type, Ecto.Enum,
      values: [
        :"transaction.earned",
        :"transaction.redeemed",
        :"transaction.reversed",
        :"import.completed"
      ]

    field :payload, :binary
    field :status, Ecto.Enum, values: [:pending, :delivered, :failed], default: :pending

    has_many :attempts, Attempt, foreign_key: :event_id

    timestamps(type: :utc_datetime_usec)
  end

  @doc "A new public id: `evt_` and a random UUID."
  @spec generate_public_id() :: String.t()
  def generate_public_id, do: "evt_" <> Ecto.UUID.generate()

  @doc "The event type of a movement's kind."
  @spec type_of(:earn | :redeem | :reversal) ::
          :"transaction.earned" | :"transaction.redeemed" | :"transaction.reversed"
  def type_of(:earn), do: :"transaction.earned"
  def type_of(:redeem), do: :"transaction.redeemed"
  def type_of(:reversal), do: :"transaction.reversed"
end
