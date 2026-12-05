defmodule LoyaltyEngine.Ledger.ReversalRequest do
  @moduledoc """
  A validated request to reverse a transaction: the public id of the
  transaction, the code of a reason from the catalog, an optional external
  reference, and the client's idempotency key (D28, D32).

  Validation adds the request's fingerprint, a SHA-256 hash of every parameter
  except the key, encoded as `RequestFields.fingerprint/1` does.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias LoyaltyEngine.Ledger.RequestFields
  alias LoyaltyEngine.Ledger.Transaction

  @type t :: %__MODULE__{
          transaction_id: String.t(),
          reason: String.t(),
          external_reference: String.t() | nil,
          idempotency_key: String.t(),
          request_fingerprint: <<_::256>>,
          acted_by_user_id: Ecto.UUID.t() | nil,
          acted_by_api_key_id: Ecto.UUID.t() | nil
        }

  @typedoc "A field that validation checks."
  @type field :: :transaction_id | :reason | :external_reference | :idempotency_key

  @typedoc "Validation errors, at most one per field."
  @type errors :: %{optional(field()) => RequestFields.error_code()}

  @required [:transaction_id, :reason, :idempotency_key]

  @primary_key false
  embedded_schema do
    field :transaction_id, :string
    field :reason, :string
    field :external_reference, :string
    field :idempotency_key, :string
    field :request_fingerprint, :binary
    # Who acts (D52), set by the use case, not by the caller's attributes.
    field :acted_by_user_id, Ecto.UUID
    field :acted_by_api_key_id, Ecto.UUID
  end

  @doc """
  Validates the attributes of a reversal and returns the request with its
  fingerprint. Input that is not a map is treated as empty.
  """
  @spec validate(term()) :: {:ok, t()} | {:error, errors()}
  def validate(attrs) do
    attrs = if is_map(attrs), do: attrs, else: %{}

    %__MODULE__{}
    |> cast(attrs, @required ++ [:external_reference])
    |> update_change(:transaction_id, &RequestFields.normalize_uuid/1)
    |> validate_required(@required)
    |> validate_length(:external_reference, max: 255, count: :codepoints)
    |> RequestFields.validate_no_nul([:reason, :external_reference])
    |> Transaction.validate_idempotency_key()
    |> apply_action(:validate)
    |> case do
      {:ok, request} -> {:ok, %{request | request_fingerprint: fingerprint(request)}}
      {:error, changeset} -> {:error, RequestFields.error_codes(changeset)}
    end
  end

  @doc """
  Validates a reversal for a use case. A transaction id that is not a UUID
  cannot belong to a transaction, so it is not found without a lookup.
  """
  @spec parse(term()) :: {:ok, t()} | {:error, {:invalid, errors()} | :transaction_not_found}
  def parse(attrs),
    do: attrs |> validate() |> RequestFields.parse(:transaction_id, :transaction_not_found)

  defp fingerprint(request) do
    RequestFields.fingerprint([
      "reversal",
      request.transaction_id,
      request.reason,
      request.external_reference
    ])
  end
end
