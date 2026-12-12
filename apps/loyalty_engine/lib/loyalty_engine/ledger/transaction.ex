defmodule LoyaltyEngine.Ledger.Transaction do
  @moduledoc """
  One business operation of the ledger, `:earn`, `:redeem`, or `:reversal`,
  with the entries it records (D24). Transactions are immutable: a mistake is
  corrected with a reversal, which refers to the transaction it reverses.

  It keeps the client's idempotency key and the SHA-256 fingerprint of its
  request forever (D28), and, since step 7.17, the user or API key that
  recorded it (D52). Its changeset checks the rules that the database also
  enforces, including that the entries sum to zero per currency.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias LoyaltyEngine.Ledger.Entry

  @type type :: :earn | :redeem | :reversal

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          public_id: Ecto.UUID.t() | nil,
          type: type() | nil,
          external_reference: String.t() | nil,
          idempotency_key: String.t() | nil,
          request_fingerprint: binary() | nil,
          reverses_id: pos_integer() | nil,
          reason: String.t() | nil,
          acted_by_user_id: Ecto.UUID.t() | nil,
          acted_by_api_key_id: Ecto.UUID.t() | nil,
          reverses: t() | Ecto.Association.NotLoaded.t() | nil,
          entries: [Entry.t()] | Ecto.Association.NotLoaded.t(),
          inserted_at: DateTime.t() | nil
        }

  # Printable ASCII, as in the database check (D28).
  @idempotency_key_format ~r/\A[\x20-\x7E]{1,255}\z/

  @schema_prefix "ledger"
  schema "transactions" do
    field :public_id, Ecto.UUID, autogenerate: true
    field :type, Ecto.Enum, values: [:earn, :redeem, :reversal]
    field :external_reference, :string
    field :idempotency_key, :string
    field :request_fingerprint, :binary
    belongs_to :reverses, __MODULE__
    field :reason, :string
    field :acted_by_user_id, Ecto.UUID
    field :acted_by_api_key_id, Ecto.UUID
    has_many :entries, Entry, preload_order: [asc: :id]

    timestamps(type: :utc_datetime_usec, updated_at: false)
  end

  @doc """
  Changeset that records a transaction with its entries. Each entry needs its
  account, a non-zero integer amount, and its account's currency.
  """
  @spec record_changeset(map()) :: Ecto.Changeset.t()
  def record_changeset(attrs) do
    %__MODULE__{}
    |> cast(attrs, [
      :type,
      :external_reference,
      :idempotency_key,
      :request_fingerprint,
      :reverses_id,
      :reason,
      :acted_by_user_id,
      :acted_by_api_key_id
    ])
    |> validate_required([:type, :idempotency_key, :request_fingerprint])
    |> validate_idempotency_key()
    |> validate_length(:request_fingerprint, is: 32, count: :bytes)
    |> validate_length(:external_reference, min: 1, max: 255, count: :codepoints)
    |> validate_reversal()
    |> cast_assoc(:entries, with: &Entry.record_changeset/2, required: true)
    |> validate_balanced()
    |> unique_constraint(:idempotency_key)
    |> unique_constraint(:reverses_id)
    |> foreign_key_constraint(:reverses_id)
    |> foreign_key_constraint(:reason)
    |> foreign_key_constraint(:acted_by_user_id)
    |> foreign_key_constraint(:acted_by_api_key_id)
    |> check_constraint(:acted_by_user_id, name: :transactions_one_actor)
  end

  @doc """
  Validates the `:idempotency_key` of a changeset: 1 to 255 printable ASCII
  characters, as the database checks (D28).
  """
  @spec validate_idempotency_key(Ecto.Changeset.t()) :: Ecto.Changeset.t()
  def validate_idempotency_key(changeset) do
    validate_format(changeset, :idempotency_key, @idempotency_key_format)
  end

  # Only a reversal refers to the transaction it reverses and gives a reason.
  defp validate_reversal(changeset) do
    reversal? = get_field(changeset, :type) == :reversal

    Enum.reduce([:reverses_id, :reason], changeset, fn field, changeset ->
      case {reversal?, get_field(changeset, field)} do
        {true, nil} ->
          add_error(changeset, field, "can't be blank", validation: :required)

        {false, value} when value != nil ->
          add_error(changeset, field, "must be blank unless the transaction is a reversal")

        _valid ->
          changeset
      end
    end)
  end

  # Runs only when every entry is valid, so each has a currency and an amount.
  defp validate_balanced(changeset) do
    entries = get_assoc(changeset, :entries)

    if entries != [] and Enum.all?(entries, & &1.valid?) and not balanced?(entries) do
      add_error(changeset, :entries, "must sum to zero per currency")
    else
      changeset
    end
  end

  defp balanced?(entries) do
    entries
    |> Enum.group_by(&get_field(&1, :currency), &get_field(&1, :amount))
    |> Enum.all?(fn {_currency, amounts} -> Enum.sum(amounts) == 0 end)
  end
end
