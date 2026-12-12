defmodule LoyaltyEngine.Ledger.Program do
  @moduledoc """
  A loyalty program of a partner and its currency of points (D24, D45). Its
  accounts hold balances in that currency. `partner_id` is the public id of
  the partner in the `Partners` context. A currency code is unique on the
  whole platform, so it names one program in every view.
  """

  use Ecto.Schema

  import Ecto.Changeset

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          public_id: Ecto.UUID.t() | nil,
          partner_id: Ecto.UUID.t() | nil,
          name: String.t() | nil,
          currency: String.t() | nil,
          inserted_at: DateTime.t() | nil
        }

  @typedoc "Why a field is invalid."
  @type error_code :: :required | :too_long | :invalid_format

  @typedoc "Validation errors, at most one per field."
  @type errors :: %{optional(:name | :currency) => error_code()}

  @max_name_length 100
  @currency_format ~r/\A[A-Z0-9]{2,10}\z/

  @schema_prefix "ledger"
  schema "programs" do
    field :public_id, Ecto.UUID, autogenerate: true
    field :partner_id, Ecto.UUID
    field :name, :string
    field :currency, :string

    timestamps(type: :utc_datetime_usec, updated_at: false)
  end

  @doc """
  Validates a new program of the partner: a trimmed name of 1 to 100 code
  points, and a currency code of 2 to 10 capital letters or digits.
  """
  @spec create_changeset(Ecto.UUID.t(), term()) :: Ecto.Changeset.t()
  def create_changeset(partner_id, attrs) do
    %__MODULE__{partner_id: partner_id}
    |> cast(if(is_map(attrs), do: attrs, else: %{}), [:name, :currency])
    |> update_change(:name, &String.trim/1)
    |> validate_required([:name, :currency], message: "required")
    |> validate_length(:name, max: @max_name_length, count: :codepoints, message: "too_long")
    |> validate_format(:currency, @currency_format, message: "invalid_format")
    |> unique_constraint(:currency)
  end

  @doc "The error code of each invalid field."
  @spec error_codes(Ecto.Changeset.t()) :: errors()
  def error_codes(changeset) do
    Map.new(changeset.errors, fn {field, {message, _opts}} ->
      {field, String.to_existing_atom(message)}
    end)
  end
end
