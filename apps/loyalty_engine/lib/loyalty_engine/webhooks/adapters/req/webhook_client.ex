defmodule LoyaltyEngine.Webhooks.Adapters.Req.WebhookClient do
  @moduledoc """
  Req adapter that posts a webhook delivery (D62): it waits for an answer as
  long as `DeliveryPolicy` says, 10 seconds, follows no redirect, and leaves
  the retries to the job mechanism.
  The configured `req_options` route the tests' requests to a stub.
  """

  @behaviour LoyaltyEngine.Webhooks.Ports.WebhookSender

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Webhooks.DeliveryPolicy

  @impl true
  @spec post(String.t(), [{String.t(), String.t()}], binary()) ::
          {:ok, pos_integer()} | {:error, String.t()}
  def post(url, headers, body) do
    timeout_ms = DeliveryPolicy.response_timeout_ms()

    options =
      Keyword.merge(
        [
          url: url,
          headers: headers,
          body: body,
          receive_timeout: timeout_ms,
          connect_options: [timeout: timeout_ms],
          redirect: false,
          retry: false,
          decode_body: false
        ],
        Config.fetch!(LoyaltyEngine.Webhooks, :req_options)
      )

    case Req.post(options) do
      {:ok, %Req.Response{status: status}} -> {:ok, status}
      {:error, exception} -> {:error, Exception.message(exception)}
    end
  end
end
