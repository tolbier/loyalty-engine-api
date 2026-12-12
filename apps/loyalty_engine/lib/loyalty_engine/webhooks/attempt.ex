defmodule LoyaltyEngine.Webhooks.Attempt do
  @moduledoc """
  One delivery attempt of an event (D62), append-only: its number, the URL
  it went to, and the response's status or the error without a response,
  such as a timeout. The response's body is not kept.
  """

  use Ecto.Schema

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          event_id: pos_integer() | nil,
          number: pos_integer() | nil,
          url: String.t() | nil,
          status_code: pos_integer() | nil,
          error: String.t() | nil,
          duration_ms: non_neg_integer() | nil,
          inserted_at: DateTime.t() | nil
        }

  @schema_prefix "webhooks"
  schema "attempts" do
    field :event_id, :id
    field :number, :integer
    field :url, :string
    field :status_code, :integer
    field :error, :string
    field :duration_ms, :integer

    timestamps(type: :utc_datetime_usec, updated_at: false)
  end

  @doc "Whether the attempt delivered the event: a `2xx` answer."
  @spec delivered?(t()) :: boolean()
  def delivered?(%__MODULE__{status_code: status}), do: status in 200..299
end
