defmodule LoyaltyEngine.Identity.ApiKey do
  @moduledoc """
  An API key of a partner's systems (D42, D47). A key's secret has the form
  `le_live_<lookup_id>_<secret>`: the lookup id finds the key, and only the
  SHA-256 hash of the whole secret is stored and compared in constant time.
  The secret is shown once, when the key is created.

  A key may be limited to a list of address ranges, at most 20, kept in
  canonical CIDR form: it then authenticates only from an address in one of
  them. Without ranges it authenticates from any address.

  A key acts as its partner until it is revoked; revoking keeps the key, with
  its last use, so the partner sees which systems had access. A revoked key
  may then be archived, the partner's deletion for good: it leaves every
  list, while the transactions it moved still name it.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias LoyaltyEngine.Identity.AddressRange

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          public_id: Ecto.UUID.t() | nil,
          partner_id: Ecto.UUID.t() | nil,
          lookup_id: String.t() | nil,
          secret_hash: binary() | nil,
          name: String.t() | nil,
          allowed_ips: [String.t()],
          last_used_at: DateTime.t() | nil,
          revoked_at: DateTime.t() | nil,
          archived_at: DateTime.t() | nil,
          created_by_user_id: Ecto.UUID.t() | nil,
          revoked_by_user_id: Ecto.UUID.t() | nil,
          inserted_at: DateTime.t() | nil
        }

  @typedoc "A new key's secret, its lookup id, and the hash that is stored."
  @type generated :: %{secret: String.t(), lookup_id: String.t(), secret_hash: binary()}

  @typedoc "Validation errors of a new key, at most one per field."
  @type errors :: %{
          optional(:name) => :required | :too_long | :invalid_format,
          optional(:allowed_ips) => :required | :too_long | :invalid_format
        }

  @prefix "le_live_"
  @max_name_length 100
  @max_allowed_ips 20

  @timestamps_opts [type: :utc_datetime_usec, updated_at: false]

  @doc "The most address ranges a key may be limited to."
  @spec max_allowed_ips() :: pos_integer()
  def max_allowed_ips, do: @max_allowed_ips

  @schema_prefix "identity"
  schema "api_keys" do
    field :public_id, Ecto.UUID, autogenerate: true
    field :partner_id, Ecto.UUID
    field :lookup_id, :string
    field :secret_hash, :binary, redact: true
    field :name, :string
    field :allowed_ips, {:array, :string}, default: []
    field :last_used_at, :utc_datetime_usec
    field :revoked_at, :utc_datetime_usec
    field :archived_at, :utc_datetime_usec
    field :created_by_user_id, Ecto.UUID
    field :revoked_by_user_id, Ecto.UUID

    timestamps()
  end

  @doc """
  Generates a key's secret: `le_live_`, a lookup id of 16 lower-case base32
  characters, `_`, and 32 random bytes in URL-safe base64.
  """
  @spec generate() :: generated()
  def generate do
    lookup_id = Base.encode32(:crypto.strong_rand_bytes(10), case: :lower, padding: false)

    secret =
      @prefix <>
        lookup_id <> "_" <> Base.url_encode64(:crypto.strong_rand_bytes(32), padding: false)

    %{secret: secret, lookup_id: lookup_id, secret_hash: hash(secret)}
  end

  @doc "The lookup id of a key's secret, or `:error` when it is not one."
  @spec lookup_id(term()) :: {:ok, String.t()} | :error
  def lookup_id(@prefix <> rest) do
    case String.split(rest, "_", parts: 2) do
      [lookup_id, secret] when lookup_id != "" and secret != "" -> {:ok, lookup_id}
      _other -> :error
    end
  end

  def lookup_id(_other), do: :error

  @doc "Whether a token is an API key's secret, by its prefix."
  @spec api_key?(term()) :: boolean()
  def api_key?(token), do: is_binary(token) and String.starts_with?(token, @prefix)

  @doc "The hash of a key's secret, as stored."
  @spec hash(String.t()) :: binary()
  def hash(secret), do: :crypto.hash(:sha256, secret)

  @doc """
  Whether a key may be used from an address: any address, `nil` for one that
  is not known included, when it has no ranges, and otherwise only an address
  in one of them.
  """
  @spec allows?(t(), :inet.ip_address() | nil) :: boolean()
  def allows?(%__MODULE__{allowed_ips: []}, _address), do: true
  def allows?(%__MODULE__{}, nil), do: false

  def allows?(%__MODULE__{allowed_ips: allowed_ips}, address) do
    Enum.any?(allowed_ips, fn text ->
      {:ok, range} = AddressRange.parse(text)
      AddressRange.member?(range, address)
    end)
  end

  @doc "Whether a secret matches a key's stored hash, compared in constant time."
  @spec matches?(t(), String.t()) :: boolean()
  def matches?(%__MODULE__{secret_hash: secret_hash}, secret),
    do: :crypto.hash_equals(hash(secret), secret_hash)

  @doc """
  Casts, trims, and validates a new key of a partner with its `name` and
  optional `allowed_ips`, with the lookup id and hash of a generated secret
  and the public id of the user who creates it (D52).
  """
  @spec create_changeset(Ecto.UUID.t(), generated(), Ecto.UUID.t(), term()) ::
          Ecto.Changeset.t()
  def create_changeset(
        partner_id,
        %{lookup_id: lookup_id, secret_hash: secret_hash},
        created_by_user_id,
        attrs
      ) do
    attrs = if is_map(attrs), do: attrs, else: %{}

    %__MODULE__{
      partner_id: partner_id,
      lookup_id: lookup_id,
      secret_hash: secret_hash,
      created_by_user_id: created_by_user_id
    }
    |> cast(attrs, [:name])
    |> cast(attrs, [:allowed_ips], empty_values: [])
    |> update_change(:name, &String.trim/1)
    |> validate_required([:name])
    |> validate_length(:name, max: @max_name_length, count: :codepoints)
    |> validate_format(:name, ~r/\A[^\x00]*\z/)
    |> validate_allowed_ips()
  end

  @doc """
  Casts and validates the `allowed_ips` that replace a key's address ranges,
  required, an empty list allowing any address.
  """
  @spec allowed_ips_changeset(t(), term()) :: Ecto.Changeset.t()
  def allowed_ips_changeset(%__MODULE__{} = api_key, attrs) do
    attrs = if is_map(attrs), do: attrs, else: %{}

    api_key
    |> cast(attrs, [:allowed_ips], empty_values: [])
    |> validate_allowed_ips_sent(attrs)
    |> validate_allowed_ips()
  end

  # `validate_required` takes an empty list as missing, but it allows any address.
  defp validate_allowed_ips_sent(changeset, attrs) do
    if Map.has_key?(attrs, :allowed_ips) or Map.has_key?(attrs, "allowed_ips"),
      do: changeset,
      else: add_error(changeset, :allowed_ips, "can't be blank", validation: :required)
  end

  # At most 20 ranges, put in canonical form; `nil` is not a list.
  defp validate_allowed_ips(changeset) do
    case fetch_field(changeset, :allowed_ips) do
      {_source, nil} ->
        add_error(changeset, :allowed_ips, "is invalid", validation: :format)

      {_source, allowed_ips} when length(allowed_ips) > @max_allowed_ips ->
        add_error(changeset, :allowed_ips, "has too many ranges", validation: :length)

      {_source, allowed_ips} ->
        canonical(changeset, allowed_ips)
    end
  end

  defp canonical(changeset, allowed_ips) do
    ranges = Enum.map(allowed_ips, &AddressRange.parse/1)

    if Enum.all?(ranges, &match?({:ok, _range}, &1)) do
      put_change(
        changeset,
        :allowed_ips,
        for({:ok, range} <- ranges, do: AddressRange.to_string(range))
      )
    else
      add_error(changeset, :allowed_ips, "is not a list of address ranges", validation: :format)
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
  defp error_code(_format), do: :invalid_format
end
