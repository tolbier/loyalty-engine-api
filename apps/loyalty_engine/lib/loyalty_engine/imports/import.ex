defmodule LoyaltyEngine.Imports.Import do
  @moduledoc """
  A file of a partner's customers and operations (D68), uploaded by a user or
  an API key. It is `processing` until none of its rows is pending, and then
  `completed`. Its progress, how many rows are applied and how many failed, is
  counted only when `ImportHistory` reads it.
  """

  use Ecto.Schema

  alias LoyaltyEngine.Imports.Row

  @typedoc "Who uploads a file: a user or an API key, by public id (D52)."
  @type actor :: {:user, Ecto.UUID.t()} | {:api_key, Ecto.UUID.t()}

  @type status :: :processing | :completed

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          public_id: Ecto.UUID.t() | nil,
          partner_id: Ecto.UUID.t() | nil,
          status: status(),
          total_rows: pos_integer() | nil,
          applied_rows: non_neg_integer(),
          failed_rows: non_neg_integer(),
          acted_by_user_id: Ecto.UUID.t() | nil,
          acted_by_api_key_id: Ecto.UUID.t() | nil,
          rows: [Row.t()] | Ecto.Association.NotLoaded.t(),
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  schema "imports" do
    field :public_id, Ecto.UUID, autogenerate: true
    field :partner_id, Ecto.UUID
    field :status, Ecto.Enum, values: [:processing, :completed], default: :processing
    field :total_rows, :integer
    field :applied_rows, :integer, virtual: true, default: 0
    field :failed_rows, :integer, virtual: true, default: 0
    field :acted_by_user_id, Ecto.UUID
    field :acted_by_api_key_id, Ecto.UUID

    has_many :rows, Row

    timestamps(type: :utc_datetime_usec)
  end

  @doc "A partner's import of a number of rows, uploaded by the actor."
  @spec new(Ecto.UUID.t(), actor(), pos_integer()) :: t()
  def new(partner_id, actor, total_rows),
    do: put_actor(%__MODULE__{partner_id: partner_id, total_rows: total_rows}, actor)

  @doc "Who uploaded the import."
  @spec actor(t()) :: actor()
  def actor(%__MODULE__{acted_by_user_id: nil, acted_by_api_key_id: id}), do: {:api_key, id}
  def actor(%__MODULE__{acted_by_user_id: id}), do: {:user, id}

  defp put_actor(import, {:user, id}), do: %{import | acted_by_user_id: id}
  defp put_actor(import, {:api_key, id}), do: %{import | acted_by_api_key_id: id}
end
