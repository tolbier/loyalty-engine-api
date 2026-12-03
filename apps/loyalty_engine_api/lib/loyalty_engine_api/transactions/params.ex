defmodule LoyaltyEngineApi.Transactions.Params do
  @moduledoc """
  Parses the `transactions` documents of the ledger actions and their
  `Idempotency-Key` header (D28) into the values the `Ledger` facade expects.
  The domain validates the values themselves. Attributes are camelCase in the
  API and snake_case in the domain.
  """

  alias LoyaltyEngineApi.JsonApi.Document

  @typedoc "Why a request cannot reach the domain."
  @type error :: Document.error() | :idempotency_key_missing

  @doc "Parses an earn or redemption document of a wallet."
  @spec movement(map(), [String.t()]) :: {:ok, map()} | {:error, error()}
  def movement(%{"wallet_id" => wallet_id} = params, key_headers) do
    with {:ok, attributes} <- Document.attributes(params, "transactions"),
         {:ok, key} <- idempotency_key(key_headers) do
      {:ok,
       %{
         wallet_id: wallet_id,
         currency: attributes["currency"],
         amount: attributes["amount"],
         external_reference: attributes["externalReference"],
         idempotency_key: key
       }}
    end
  end

  @doc "Parses a reversal document of a transaction."
  @spec reversal(map(), [String.t()]) :: {:ok, map()} | {:error, error()}
  def reversal(%{"transaction_id" => transaction_id} = params, key_headers) do
    with {:ok, attributes} <- Document.attributes(params, "transactions"),
         {:ok, key} <- idempotency_key(key_headers) do
      {:ok,
       %{
         transaction_id: transaction_id,
         reason: attributes["reason"],
         external_reference: attributes["externalReference"],
         idempotency_key: key
       }}
    end
  end

  @doc "The API name of a domain attribute, for error pointers."
  @spec attribute_name(atom()) :: String.t()
  def attribute_name(:external_reference), do: "externalReference"
  def attribute_name(field), do: Atom.to_string(field)

  # One header is the key; the domain validates its value. A repeated header
  # is ambiguous, so it is a bad request.
  defp idempotency_key([key]), do: {:ok, key}
  defp idempotency_key([]), do: {:error, :idempotency_key_missing}
  defp idempotency_key(_keys), do: {:error, :bad_request}
end
