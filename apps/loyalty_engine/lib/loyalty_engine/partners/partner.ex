defmodule LoyaltyEngine.Partners.Partner do
  @moduledoc """
  A company that runs loyalty programs on the platform (D42, D45). Its
  programs live in the `Ledger` context and its staff in `Identity`, which
  refer to it by `public_id`; `id` never leaves this context. A name is
  trimmed, required, at most 100 code points, and unique without regard to
  case.
  """

  use Ecto.Schema

  import Ecto.Changeset

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          public_id: Ecto.UUID.t() | nil,
          name: String.t() | nil,
          inserted_at: DateTime.t() | nil
        }

  @typedoc "Why a field is invalid."
  @type error_code :: :required | :too_long

  @typedoc "Validation errors, at most one per field."
  @type errors :: %{optional(:name) => error_code()}

  @max_name_length 100

  @schema_prefix "partners"
  schema "partners" do
    field :public_id, Ecto.UUID, autogenerate: true
    field :name, :string

    timestamps(type: :utc_datetime_usec, updated_at: false)
  end

  @doc "Validates the attributes of a new partner."
  @spec create_changeset(term()) :: Ecto.Changeset.t()
  def create_changeset(attrs) do
    %__MODULE__{}
    |> cast(if(is_map(attrs), do: attrs, else: %{}), [:name])
    |> update_change(:name, &String.trim/1)
    |> validate_required([:name], message: "required")
    |> validate_length(:name, max: @max_name_length, count: :codepoints, message: "too_long")
    |> unique_constraint(:name, name: :partners_lower_name_index)
  end

  @doc "The error code of each invalid field."
  @spec error_codes(Ecto.Changeset.t()) :: errors()
  def error_codes(changeset) do
    Map.new(changeset.errors, fn {field, {message, _opts}} ->
      {field, String.to_existing_atom(message)}
    end)
  end
end
