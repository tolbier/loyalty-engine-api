defmodule LoyaltyEngine.Identity.UserToken do
  @moduledoc """
  A token of a user, stored as the SHA-256 hash of its secret (D42). Its
  `context` says what it is for, with the validity it has by default, which
  is configured (D70):

  - `:sign_in_link`, the token of an emailed link, used once within 15
    minutes;
  - `:invitation`, the token of a new user's emailed invitation, used once
    within 7 days (D51);
  - `:session`, a session of the web client, valid for 60 days;
  - `:personal`, a named token for the user's tools, valid until its
    `expires_at`, 24 hours after it is created unless the user asks for up
    to 30 days (step 11.4), or until revoked;
  - `:demo_link`, an operator's permanent demo link, which signs in any
    number of times until deleted, at most one per user (D65);
  - `:email_verification`, the token of a link sent to another email of the
    user, which keeps that `email`, used once within 15 minutes (D67).

  `generate/1` creates a secret and its hash; the secret is given to the user
  once and never stored.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias LoyaltyEngine.Identity.User

  @type context ::
          :sign_in_link | :invitation | :session | :personal | :demo_link | :email_verification

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          public_id: Ecto.UUID.t() | nil,
          user_id: pos_integer() | nil,
          context: context() | nil,
          token_hash: binary() | nil,
          name: String.t() | nil,
          email: String.t() | nil,
          expires_at: DateTime.t() | nil,
          inserted_at: DateTime.t() | nil
        }

  @typedoc "Validation errors of a personal token, at most one per field."
  @type errors :: %{
          optional(:name) => :required | :too_long,
          optional(:expires_in_days) => :out_of_range
        }

  @max_name_length 100

  @timestamps_opts [type: :utc_datetime_usec, updated_at: false]

  @schema_prefix "identity"
  schema "users_tokens" do
    field :public_id, Ecto.UUID, autogenerate: true

    field :context, Ecto.Enum,
      values: [:sign_in_link, :invitation, :session, :personal, :demo_link, :email_verification]

    field :token_hash, :binary, redact: true
    field :name, :string
    field :email, :string
    field :expires_at, :utc_datetime_usec
    belongs_to :user, User

    timestamps()
  end

  @doc """
  Generates a random secret, with an optional prefix that makes it
  recognizable, and its hash.
  """
  @spec generate(String.t()) :: {secret :: String.t(), hash :: binary()}
  def generate(prefix \\ "") do
    secret = prefix <> Base.url_encode64(:crypto.strong_rand_bytes(32), padding: false)
    {secret, hash(secret)}
  end

  @doc "The hash of a secret, as stored."
  @spec hash(String.t()) :: binary()
  def hash(secret), do: :crypto.hash(:sha256, secret)

  @doc """
  Casts, trims, and validates the attributes of a new personal token: its
  `name`, and the `expires_in_days` it lasts, from 1 to `max_days`, or `nil`
  when unset, for the default validity.
  """
  @spec personal_changeset(term(), pos_integer()) :: Ecto.Changeset.t()
  def personal_changeset(attrs, max_days) do
    attrs =
      if is_map(attrs), do: Map.reject(attrs, fn {_key, value} -> is_nil(value) end), else: %{}

    {%{}, %{name: :string, expires_in_days: :integer}}
    |> cast(attrs, [:name, :expires_in_days])
    |> update_change(:name, &String.trim/1)
    |> validate_required([:name])
    |> validate_length(:name, max: @max_name_length, count: :codepoints)
    |> validate_format(:name, ~r/\A[^\x00]*\z/)
    |> validate_whole_days(attrs)
    |> validate_number(:expires_in_days,
      greater_than_or_equal_to: 1,
      less_than_or_equal_to: max_days
    )
  end

  # Only an integer is a number of days: casting would also take "7".
  defp validate_whole_days(changeset, attrs) do
    case Map.get(attrs, :expires_in_days, Map.get(attrs, "expires_in_days")) do
      days when is_nil(days) or is_integer(days) ->
        changeset

      _other ->
        add_error(changeset, :expires_in_days, "is not a whole number", validation: :number)
    end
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
  defp error_code(:number), do: :out_of_range
  defp error_code(:cast), do: :out_of_range
  defp error_code(_format), do: :required
end
