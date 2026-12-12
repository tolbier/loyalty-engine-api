defmodule LoyaltyEngine.Webhooks.Signature do
  @moduledoc """
  The signature of a delivery, as [Standard Webhooks](https://www.standardwebhooks.com/)
  defines it (D62): `v1,` and the Base64 HMAC-SHA256 of `id.timestamp.body`
  with the endpoint's secret. A partner checks it, and rejects a timestamp
  further from its clock than `DeliveryPolicy` tolerates, 5 minutes.
  """

  alias LoyaltyEngine.Webhooks.DeliveryPolicy
  alias LoyaltyEngine.Webhooks.Endpoint

  @typedoc "Why a delivery does not verify."
  @type verify_error :: :missing_headers | :expired | :invalid_signature

  @doc "The headers that identify, date, and sign a delivery."
  @spec headers(String.t(), String.t(), integer(), binary()) :: [{String.t(), String.t()}]
  def headers(secret, event_id, timestamp, body) do
    [
      {"webhook-id", event_id},
      {"webhook-timestamp", Integer.to_string(timestamp)},
      {"webhook-signature", sign(secret, event_id, timestamp, body)}
    ]
  end

  @doc "The signature of the body sent under the event's id at the timestamp, in Unix seconds."
  @spec sign(String.t(), String.t(), integer(), binary()) :: String.t()
  def sign(secret, event_id, timestamp, body) do
    content = "#{event_id}.#{timestamp}.#{body}"
    mac = :crypto.mac(:hmac, :sha256, Endpoint.signing_key(secret), content)
    "v1," <> Base.encode64(mac)
  end

  @doc """
  Verifies a delivery as its partner does: its headers, from any list of
  `{name, value}` pairs with lowercase names, such as a `Plug.Conn`'s, must
  hold an id, a timestamp within the policy's tolerance of `now`, in Unix seconds, and a
  `v1` signature of the body with the secret among the signatures they list,
  compared in constant time.
  """
  @spec verify(String.t(), [{String.t(), String.t()}], binary(), integer()) ::
          :ok | {:error, verify_error()}
  def verify(secret, headers, body, now) do
    with {:ok, id, timestamp, signatures} <- read(headers),
         :ok <- fresh(timestamp, now) do
      expected = sign(secret, id, timestamp, body)

      if Enum.any?(signatures, &same?(&1, expected)),
        do: :ok,
        else: {:error, :invalid_signature}
    end
  end

  defp read(headers) do
    with {"webhook-id", id} <- List.keyfind(headers, "webhook-id", 0),
         {"webhook-timestamp", timestamp} <- List.keyfind(headers, "webhook-timestamp", 0),
         {timestamp, ""} <- Integer.parse(timestamp),
         {"webhook-signature", signatures} <- List.keyfind(headers, "webhook-signature", 0) do
      {:ok, id, timestamp, String.split(signatures, " ", trim: true)}
    else
      _missing -> {:error, :missing_headers}
    end
  end

  # In constant time, so a signature cannot be guessed byte by byte.
  defp same?(signature, expected),
    do: byte_size(signature) == byte_size(expected) and :crypto.hash_equals(signature, expected)

  defp fresh(timestamp, now) do
    if abs(now - timestamp) <= DeliveryPolicy.signature_tolerance_s(),
      do: :ok,
      else: {:error, :expired}
  end
end
