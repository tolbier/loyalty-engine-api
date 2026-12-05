defmodule LoyaltyEngine.Identity.User do
  @moduledoc """
  A person who signs in, identified by their email (D42). It is the context's
  entity and its Ecto schema. `public_id` identifies the user outside this
  context; `id` never leaves it.

  Roles come from the user and their links: `operator` is a flag of the user,
  while the partner and member roles will come from links to a partner and to
  a member (steps 7.6 and 7.7).
  """

  use Ecto.Schema

  import Ecto.Changeset

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          public_id: Ecto.UUID.t() | nil,
          email: String.t() | nil,
          operator: boolean(),
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  @typedoc "A role of a user."
  @type role :: :operator

  @typedoc "Why a field is invalid."
  @type error_code :: :required | :invalid_format

  @typedoc "Validation errors, at most one per field."
  @type errors :: %{optional(:email) => error_code()}

  @email_format ~r/\A[^\s@\x00]+@[^\s@\x00]+\.[^\s@\x00]+\z/

  @timestamps_opts [type: :utc_datetime_usec]

  schema "users" do
    field :public_id, Ecto.UUID, autogenerate: true
    field :email, :string
    field :operator, :boolean, default: false

    timestamps()
  end

  @doc """
  Casts, trims, and validates a new user. Input that is not a map is treated
  as empty. The changeset translates the unique email index when inserted.
  """
  @spec registration_changeset(term()) :: Ecto.Changeset.t()
  def registration_changeset(attrs) do
    attrs = if is_map(attrs), do: attrs, else: %{}

    %__MODULE__{}
    |> cast(attrs, [:email, :operator])
    |> update_change(:email, &String.trim/1)
    |> validate_required([:email])
    |> validate_format(:email, @email_format)
    |> unique_constraint(:email, name: :users_lower_email_index)
  end

  @doc "Returns the first error code of each invalid field of a changeset."
  @spec error_codes(Ecto.Changeset.t()) :: errors()
  def error_codes(%Ecto.Changeset{errors: errors}) do
    errors
    |> Enum.reverse()
    |> Map.new(fn {field, {_message, opts}} -> {field, error_code(opts[:validation])} end)
  end

  @doc "The roles of a user."
  @spec roles(t()) :: [role()]
  def roles(%__MODULE__{operator: true}), do: [:operator]
  def roles(%__MODULE__{}), do: []

  defp error_code(:required), do: :required
  defp error_code(validation) when validation in [:format, :cast], do: :invalid_format
end
