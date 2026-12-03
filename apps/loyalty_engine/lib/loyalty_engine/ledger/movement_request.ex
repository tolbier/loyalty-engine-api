defmodule LoyaltyEngine.Ledger.MovementRequest do
  @moduledoc """
  A validated request to move points between a member's account and a system
  account of a program: an `:earn` or a `:redeem`. It has the wallet, the
  program's currency, a positive integer amount, an optional external
  reference, and the client's idempotency key (D28).

  Validation adds the request's fingerprint, a SHA-256 hash of the type and
  every parameter except the key, so a retry with the same key can be told apart from the same
  key reused for another request. The fingerprint is stored forever, so it
  hashes an explicit encoding of the parameters, independent of the runtime.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "The kind of movement."
  @type type :: :earn | :redeem

  @type t :: %__MODULE__{
          type: type(),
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
    field :type, Ecto.Enum, values: [:earn, :redeem]
    field :wallet_id, :string
    field :currency, :string
    field :amount, :integer
    field :external_reference, :string
    field :idempotency_key, :string
    field :request_fingerprint, :binary
  end

  @doc """
  Validates the attributes of a movement of the given type and returns the
  request with its fingerprint. Input that is not a map is treated as empty.
  """
  @spec validate(type(), term()) :: {:ok, t()} | {:error, errors()}
  def validate(type, attrs) when type in [:earn, :redeem] do
    attrs = if is_map(attrs), do: attrs, else: %{}

    %__MODULE__{type: type}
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

  @doc """
  Validates a movement for a use case. A wallet id that is not a UUID cannot
  belong to a wallet, so it is reported as not found without a lookup.
  """
  @spec parse(type(), term()) ::
          {:ok, t()} | {:error, {:invalid, errors()} | :wallet_not_found}
  def parse(type, attrs) do
    with {:ok, request} <- validate(type, attrs) |> invalid_on_error(),
         {:ok, _uuid} <- Ecto.UUID.cast(request.wallet_id) |> not_found_on_error() do
      {:ok, request}
    end
  end

  defp invalid_on_error({:error, errors}), do: {:error, {:invalid, errors}}
  defp invalid_on_error(ok), do: ok

  defp not_found_on_error(:error), do: {:error, :wallet_not_found}
  defp not_found_on_error(ok), do: ok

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
      Atom.to_string(request.type),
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
