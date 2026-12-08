defmodule LoyaltyEngine.Webhooks.Signature do
  @moduledoc """
  The signature of a delivery, as [Standard Webhooks](https://www.standardwebhooks.com/)
  defines it (D62): `v1,` and the Base64 HMAC-SHA256 of `id.timestamp.body`
  with the endpoint's secret. A partner checks it, and rejects a timestamp
  more than 5 minutes from its clock.
  """

  alias LoyaltyEngine.Webhooks.Endpoint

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
end
