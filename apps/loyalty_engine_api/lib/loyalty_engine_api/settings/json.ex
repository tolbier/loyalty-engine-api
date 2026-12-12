defmodule LoyaltyEngineApi.Settings.JSON do
  @moduledoc """
  Renders the API's limits in force (D71) as the JSON:API singleton
  `settings`, whose id is always `current`.
  """

  use LoyaltyEngineApi, :verified_routes

  @doc "A document with the limits in force."
  @spec show(LoyaltyEngine.Settings.t()) :: map()
  def show(settings) do
    %{webhooks: webhooks, imports: imports, pagination: pagination} = settings

    %{
      data: %{
        type: "settings",
        id: "current",
        attributes: %{
          webhooks: %{
            maxAttempts: webhooks.max_attempts,
            retryDelaysSeconds: webhooks.retry_delays_s,
            responseTimeoutSeconds: webhooks.response_timeout_s,
            signatureToleranceSeconds: webhooks.signature_tolerance_s
          },
          imports: %{
            maxBytes: imports.max_bytes,
            maxLines: imports.max_lines,
            maxLineBytes: imports.max_line_bytes
          },
          pagination: %{defaultSize: pagination.default_size, maxSize: pagination.max_size},
          movements: %{maxAmount: settings.movements.max_amount},
          apiKeys: %{maxAllowedIps: settings.api_keys.max_allowed_ips}
        },
        links: %{self: ~p"/api/v1/settings"}
      }
    }
  end
end
