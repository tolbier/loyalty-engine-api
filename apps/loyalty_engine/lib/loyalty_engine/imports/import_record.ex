defmodule LoyaltyEngine.Imports.ImportRecord do
  @moduledoc """
  Reads the record of a line of an imported file (D68): a customer, or an
  operation on one. It checks that the fields are there and of the right
  type, and ignores any other field; whether their values are acceptable,
  such as an email's format, is the outcome of applying the row.
  """

  @typedoc "What a record is."
  @type kind :: :customer | :operation

  @typedoc "The fields of a record but its customer reference; `nil` when not given."
  @type data :: %{atom() => String.t() | integer() | nil}

  @type t :: %{record: kind(), customer_reference: String.t(), data: data()}

  @typedoc "Why a line has no valid record; an invalid field, with its name in the file."
  @type error :: :invalid_json | :unknown_record | {:invalid_field, String.t()}

  # Each field of a record: its name in the file and its type.
  @customer_fields [
    customer_reference: {"customerReference", :required_text},
    name: {"name", :optional_text},
    email: {"email", :optional_text}
  ]

  @operation_fields [
    customer_reference: {"customerReference", :required_text},
    operation_id: {"operationId", :operation_id},
    type: {"type", :operation_type},
    currency: {"currency", :required_text},
    amount: {"amount", :integer},
    external_reference: {"externalReference", :optional_text}
  ]

  # It becomes part of an idempotency key, of at most 255 characters (D28).
  @operation_id ~r/\A[\x20-\x7E]{1,200}\z/

  @doc "The record of a line, a JSON object."
  @spec parse(binary()) :: {:ok, t()} | {:error, error()}
  def parse(line) do
    with {:ok, object} <- decode(line),
         {:ok, kind, fields} <- kind(object),
         {:ok, values} <- values(object, fields) do
      {reference, data} = Map.pop!(values, :customer_reference)
      {:ok, %{record: kind, customer_reference: String.trim(reference), data: data}}
    end
  end

  defp decode(line) do
    case Jason.decode(line) do
      {:ok, %{} = object} -> {:ok, object}
      _other -> {:error, :invalid_json}
    end
  end

  defp kind(%{"record" => "customer"}), do: {:ok, :customer, @customer_fields}
  defp kind(%{"record" => "operation"}), do: {:ok, :operation, @operation_fields}
  defp kind(_object), do: {:error, :unknown_record}

  defp values(object, fields) do
    Enum.reduce_while(fields, {:ok, %{}}, fn {field, {name, type}}, {:ok, values} ->
      value = object[name]

      if valid?(type, value),
        do: {:cont, {:ok, Map.put(values, field, value)}},
        else: {:halt, {:error, {:invalid_field, name}}}
    end)
  end

  defp valid?(:required_text, value), do: text?(value) and String.trim(value) != ""
  defp valid?(:optional_text, value), do: is_nil(value) or text?(value)
  defp valid?(:operation_id, value), do: is_binary(value) and value =~ @operation_id
  defp valid?(:operation_type, value), do: value in ["earn", "redeem"]
  defp valid?(:integer, value), do: is_integer(value)

  # PostgreSQL cannot store a NUL character.
  defp text?(value), do: is_binary(value) and not String.contains?(value, <<0>>)
end
