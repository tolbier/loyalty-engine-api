defmodule LoyaltyEngine.Ledger.EarnRequest do
  @moduledoc """
  A validated request to earn points: the wallet, the program's currency, a
  positive integer amount, an optional external reference, and the client's
  idempotency key (D28).

  Validation adds the request's fingerprint, a SHA-256 hash of every parameter
  except the key, so a retry with the same key can be told apart from the same
  key reused for another request. The fingerprint is stored forever, so it
  hashes an explicit encoding of the parameters, independent of the runtime.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias LoyaltyEngine.Ledger.Transaction

  @type t :: %__MODULE__{
          wallet_id: String.t(),
          currency: String.t(),
          amount: pos_integer(),
          external_reference: String.t() | nil,
          idempotency_key: String.t(),
          request_fingerprint: <<_::256>>
        }

  @typedoc "A field that validation checks."
  @type field :: :wallet_id | :currency | :amount | :external_reference | :idempotency_key

  @typedoc "Why a field is invalid."
  @type error_code :: :required | :invalid_format | :not_positive | :too_long

  @typedoc "Validation errors, at most one per field."
  @type errors :: %{optional(field()) => error_code()}

  @required [:wallet_id, :currency, :amount, :idempotency_key]

  @primary_key false
  embedded_schema do
    field :wallet_id, :string
    field :currency, :string
    field :amount, :integer
    field :external_reference, :string
    field :idempotency_key, :string
    field :request_fingerprint, :binary
  end

  @doc """
  Validates the attributes of an earn and returns the request with its
  fingerprint. Input that is not a map is treated as empty.
  """
  @spec validate(term()) :: {:ok, t()} | {:error, errors()}
  def validate(attrs) do
    attrs = if is_map(attrs), do: attrs, else: %{}

    %__MODULE__{}
    |> cast(attrs, @required ++ [:external_reference])
    |> update_change(:wallet_id, &normalize_uuid/1)
    |> validate_required(@required)
    |> validate_number(:amount, greater_than: 0)
    |> validate_length(:external_reference, max: 255)
    |> Transaction.validate_idempotency_key()
    |> apply_action(:validate)
    |> case do
      {:ok, request} -> {:ok, %{request | request_fingerprint: fingerprint(request)}}
      {:error, changeset} -> {:error, error_codes(changeset)}
    end
  end

  # A UUID is compared in lowercase, so it fingerprints alike in any case. Any
  # other id is kept, and its wallet is not found.
  defp normalize_uuid(id) do
    case Ecto.UUID.cast(id) do
      {:ok, uuid} -> uuid
      :error -> id
    end
  end

  # Each parameter is prefixed by its byte size, so no two requests encode
  # alike, and a missing external reference differs from any value.
  defp fingerprint(request) do
    [
      "earn",
      request.wallet_id,
      request.currency,
      Integer.to_string(request.amount),
      request.external_reference || <<0>>
    ]
    |> Enum.map(&[Integer.to_string(byte_size(&1)), ":", &1])
    |> then(&:crypto.hash(:sha256, &1))
  end

  defp error_codes(%Ecto.Changeset{errors: errors}) do
    errors
    |> Enum.reverse()
    |> Map.new(fn {field, {_message, opts}} -> {field, error_code(opts[:validation])} end)
  end

  defp error_code(:required), do: :required
  defp error_code(:number), do: :not_positive
  defp error_code(:length), do: :too_long
  defp error_code(validation) when validation in [:format, :cast], do: :invalid_format
end
