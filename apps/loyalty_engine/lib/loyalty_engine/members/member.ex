defmodule LoyaltyEngine.Members.Member do
  @moduledoc """
  A person who participates in the loyalty programme. It is the context's
  entity and its Ecto schema.

  `public_id` is the member's identity outside the `Members` context: other
  contexts, such as `Ledger`, and the API refer to the member by it. `id` is
  the internal database id, which never leaves this context.

  The registration rules live in `registration_changeset/1`: values are
  trimmed, a name is required and has at most 100 code points, as the
  `members_name_length` constraint counts them, and an email is
  required and has a basic `local@domain.tld` format.
  """

  use Ecto.Schema

  import Ecto.Changeset

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          public_id: Ecto.UUID.t() | nil,
          name: String.t() | nil,
          email: String.t() | nil,
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  @typedoc "A field that registration validates."
  @type field :: :name | :email

  @typedoc "Why a field is invalid."
  @type error_code :: :required | :too_long | :invalid_format

  @typedoc "Validation errors, at most one per field."
  @type errors :: %{optional(field()) => error_code()}

  @fields [:name, :email]
  @max_name_length 100
  @email_format ~r/\A[^\s@]+@[^\s@]+\.[^\s@]+\z/
  # PostgreSQL text cannot store NUL, so it is a field error, not a failed insert.
  @without_nul ~r/\A[^\x00]*\z/

  @timestamps_opts [type: :utc_datetime_usec]

  schema "members" do
    field :public_id, Ecto.UUID, autogenerate: true
    field :name, :string
    field :email, :string

    timestamps()
  end

  @doc """
  Casts, normalizes, and validates the data of a new member. Input that is not
  a map is treated as empty. The changeset also translates the unique email
  index when it is inserted.
  """
  @spec registration_changeset(term()) :: Ecto.Changeset.t()
  def registration_changeset(attrs) do
    attrs = if is_map(attrs), do: attrs, else: %{}

    %__MODULE__{}
    |> cast(attrs, @fields)
    |> update_change(:name, &String.trim/1)
    |> update_change(:email, &String.trim/1)
    |> validate_required(@fields)
    |> validate_length(:name, max: @max_name_length, count: :codepoints)
    |> validate_format(:email, @email_format)
    |> validate_format(:name, @without_nul)
    |> validate_format(:email, @without_nul)
    |> unique_constraint(:email, name: :members_lower_email_index)
  end

  @doc "Returns the first error code of each invalid field of a changeset."
  @spec error_codes(Ecto.Changeset.t()) :: errors()
  def error_codes(%Ecto.Changeset{errors: errors}) do
    errors
    |> Enum.reverse()
    |> Map.new(fn {field, {_message, opts}} -> {field, error_code(opts[:validation])} end)
  end

  defp error_code(:required), do: :required
  defp error_code(:length), do: :too_long
  defp error_code(validation) when validation in [:format, :cast], do: :invalid_format
end
