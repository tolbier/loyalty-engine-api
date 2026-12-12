defmodule LoyaltyEngine.Identity.User do
  @moduledoc """
  A person who signs in, identified by their email (D42). It is the context's
  entity and its Ecto schema. `public_id` identifies the user outside this
  context; `id` never leaves it. `last_signed_in_at` is `nil` until the user
  first signs in, as for an invited operator (D64).

  Roles come from the user and their links: `operator` is a flag of the user,
  `partner_user` comes from `partner_id`, the public id of the partner in the
  `Partners` context whose staff the user is (D45), and `member` from their
  links to members of the `Members` context, made when they sign in (D67).
  The links must be loaded to read the roles.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias LoyaltyEngine.Identity.UserMember

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          public_id: Ecto.UUID.t() | nil,
          email: String.t() | nil,
          operator: boolean(),
          partner_id: Ecto.UUID.t() | nil,
          last_signed_in_at: DateTime.t() | nil,
          user_members: [UserMember.t()] | Ecto.Association.NotLoaded.t(),
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  @typedoc "A role of a user."
  @type role :: :operator | :partner_user | :member

  @typedoc "Why a field is invalid."
  @type error_code :: :required | :invalid_format

  @typedoc "Validation errors, at most one per field."
  @type errors :: %{optional(:email | :partner_id) => error_code()}

  @email_format ~r/\A[^\s@\x00]+@[^\s@\x00]+\.[^\s@\x00]+\z/

  @timestamps_opts [type: :utc_datetime_usec]

  @schema_prefix "identity"
  schema "users" do
    field :public_id, Ecto.UUID, autogenerate: true
    field :email, :string
    field :operator, :boolean, default: false
    field :partner_id, Ecto.UUID
    field :last_signed_in_at, :utc_datetime_usec
    has_many :user_members, UserMember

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
    |> cast(attrs, [:email, :operator, :partner_id])
    |> validate_email()
    |> unique_constraint(:email, name: :users_lower_email_index)
    |> foreign_key_constraint(:partner_id)
  end

  @doc """
  Casts, trims, and validates an email alone, by the rules of a registration.
  Input that is not a string is treated as missing.
  """
  @spec email_changeset(term()) :: Ecto.Changeset.t()
  def email_changeset(email) do
    %__MODULE__{}
    |> cast(%{email: if(is_binary(email), do: email)}, [:email])
    |> validate_email()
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
  def roles(%__MODULE__{operator: operator, partner_id: partner_id} = user) do
    flags = [operator: operator, partner_user: partner_id != nil, member: member_ids(user) != []]
    for {role, true} <- flags, do: role
  end

  @doc "The public ids of the members the user is, in the order they were linked (D67)."
  @spec member_ids(t()) :: [Ecto.UUID.t()]
  def member_ids(%__MODULE__{user_members: links}) when is_list(links),
    do: Enum.map(links, & &1.member_id)

  @doc """
  Whether the user manages the partner's settings, such as its API keys and
  its webhook endpoint: its own users, and operators, who act for any
  partner (D52).
  """
  @spec manages_partner?(t(), Ecto.UUID.t()) :: boolean()
  def manages_partner?(%__MODULE__{operator: true}, _partner_id), do: true
  def manages_partner?(%__MODULE__{partner_id: partner_id}, partner_id), do: is_binary(partner_id)
  def manages_partner?(%__MODULE__{}, _partner_id), do: false

  defp validate_email(changeset) do
    changeset
    |> update_change(:email, &String.trim/1)
    |> validate_required([:email])
    |> validate_format(:email, @email_format)
  end

  defp error_code(:required), do: :required
  defp error_code(validation) when validation in [:format, :cast], do: :invalid_format
end
