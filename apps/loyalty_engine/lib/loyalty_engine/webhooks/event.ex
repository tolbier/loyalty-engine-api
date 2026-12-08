defmodule LoyaltyEngine.Webhooks.Event do
  @moduledoc """
  The notification of one movement to its partner (D62). Its public id,
  `evt_…`, is sent as `webhook-id` in every attempt, so the partner drops a
  duplicate. Its payload is built once and every attempt sends the same bytes.
  It is `pending` until an attempt is answered with a `2xx`, then
  `delivered`, or `failed` after its last attempt.
  """

  use Ecto.Schema

  alias LoyaltyEngine.Webhooks.Attempt

  @type type :: :"transaction.earned" | :"transaction.redeemed" | :"transaction.reversed"
  @type status :: :pending | :delivered | :failed

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          public_id: String.t() | nil,
          partner_id: Ecto.UUID.t() | nil,
          transaction_id: Ecto.UUID.t() | nil,
          type: type() | nil,
          payload: binary() | nil,
          status: status(),
          attempts: [Attempt.t()] | Ecto.Association.NotLoaded.t(),
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  schema "webhook_events" do
    field :public_id, :string
    field :partner_id, Ecto.UUID
    field :transaction_id, Ecto.UUID

    field :type, Ecto.Enum,
      values: [:"transaction.earned", :"transaction.redeemed", :"transaction.reversed"]

    field :payload, :binary
    field :status, Ecto.Enum, values: [:pending, :delivered, :failed], default: :pending

    has_many :attempts, Attempt, foreign_key: :event_id

    timestamps(type: :utc_datetime_usec)
  end

  @doc "A new public id: `evt_` and a random UUID."
  @spec generate_public_id() :: String.t()
  def generate_public_id, do: "evt_" <> Ecto.UUID.generate()

  @doc "The event type of a movement's kind."
  @spec type_of(:earn | :redeem | :reversal) :: type()
  def type_of(:earn), do: :"transaction.earned"
  def type_of(:redeem), do: :"transaction.redeemed"
  def type_of(:reversal), do: :"transaction.reversed"
end
