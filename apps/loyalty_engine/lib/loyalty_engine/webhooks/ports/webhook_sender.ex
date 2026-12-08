defmodule LoyaltyEngine.Webhooks.Ports.WebhookSender do
  @moduledoc "Outbound port of `DeliverEvent`: the HTTP client that posts a delivery (D62)."

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Posts the body with the headers and returns the response's status, or a
  short description of the error when no response arrived in 10 seconds.
  """
  @callback post(url :: String.t(), [{String.t(), String.t()}], body :: binary()) ::
              {:ok, pos_integer()} | {:error, String.t()}
end
