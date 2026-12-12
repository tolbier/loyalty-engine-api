defmodule LoyaltyEngine.Members.Enrolment do
  @moduledoc """
  A partner's customer: the link between a partner and a global member, with
  the customer reference and name the partner gave (D46). It is the context's
  entity and its Ecto schema.

  A partner sees its members only through their enrolments. The customer
  reference is unique per partner, and a partner enrols a member at most once.
  The enrolment rules live in `enrolment_changeset/2`: values are trimmed, a
  customer reference and a name are required and have at most 100 code points,
  as the `enrolments_*_length` constraints count them, and an email is
  required and has a basic `local@domain.tld` format. The email only finds or
  creates the member, which keeps it: `email` is virtual, for the input.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias LoyaltyEngine.Members.Member

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          partner_id: Ecto.UUID.t() | nil,
          member_id: pos_integer() | nil,
          member: Member.t() | Ecto.Association.NotLoaded.t() | nil,
          customer_reference: String.t() | nil,
          name: String.t() | nil,
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  @typedoc "A field that enrolment validates."
  @type field :: :customer_reference | :name | :email

  @typedoc "Why a field is invalid."
  @type error_code :: :required | :too_long | :invalid_format

  @typedoc "Validation errors, at most one per field."
  @type errors :: %{optional(field()) => error_code()}

  @fields [:customer_reference, :name, :email]
  @max_length 100
  @email_format ~r/\A[^\s@]+@[^\s@]+\.[^\s@]+\z/
  # PostgreSQL text cannot store NUL, so it is a field error, not a failed insert.
  @without_nul ~r/\A[^\x00]*\z/

  @timestamps_opts [type: :utc_datetime_usec]

  @schema_prefix "members"
  schema "enrolments" do
    field :partner_id, Ecto.UUID
    belongs_to :member, Member
    field :customer_reference, :string
    field :name, :string
    field :email, :string, virtual: true

    timestamps()
  end

  @doc """
  Casts, normalizes, and validates a partner's enrolment of a customer. Input
  that is not a map is treated as empty. The member is linked when it is
  stored, and the changeset translates the unique indexes then.
  """
  @spec enrolment_changeset(Ecto.UUID.t(), term()) :: Ecto.Changeset.t()
  def enrolment_changeset(partner_id, attrs) do
    attrs = if is_map(attrs), do: attrs, else: %{}

    %__MODULE__{partner_id: partner_id}
    |> cast(attrs, @fields)
    |> update_change(:customer_reference, &String.trim/1)
    |> update_change(:email, &String.trim/1)
    |> validate_required(@fields)
    |> validate_length(:customer_reference, max: @max_length, count: :codepoints)
    |> validate_name()
    |> validate_format(:email, @email_format)
    |> validate_without_nul([:customer_reference, :email])
    |> unique_constraint(:customer_reference,
      name: :enrolments_partner_id_customer_reference_index
    )
    |> unique_constraint(:member_id, name: :enrolments_partner_id_member_id_index)
  end

  @doc "Changes the name of an enrolment, with the same rules as when it was made."
  @spec name_changeset(t(), term()) :: Ecto.Changeset.t()
  def name_changeset(%__MODULE__{} = enrolment, name) do
    enrolment
    |> cast(%{name: name}, [:name])
    |> validate_required([:name])
    |> validate_name()
  end

  @doc "Returns the first error code of each invalid field of a changeset."
  @spec error_codes(Ecto.Changeset.t()) :: errors()
  def error_codes(%Ecto.Changeset{errors: errors}) do
    errors
    |> Enum.reverse()
    |> Map.new(fn {field, {_message, opts}} -> {field, error_code(opts[:validation])} end)
  end

  defp validate_name(changeset) do
    changeset
    |> update_change(:name, &String.trim/1)
    |> validate_length(:name, max: @max_length, count: :codepoints)
    |> validate_without_nul([:name])
  end

  defp validate_without_nul(changeset, fields),
    do: Enum.reduce(fields, changeset, &validate_format(&2, &1, @without_nul))

  defp error_code(:required), do: :required
  defp error_code(:length), do: :too_long
  defp error_code(validation) when validation in [:format, :cast], do: :invalid_format
end
