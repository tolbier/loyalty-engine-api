defmodule LoyaltyEngineApi.Endpoint do
  use Phoenix.Endpoint, otp_app: :loyalty_engine_api

  # Enabled in development by the :code_reloader setting.
  if code_reloading? do
    plug Phoenix.CodeReloader
  end

  plug Plug.RequestId
  plug Plug.Telemetry, event_prefix: [:phoenix, :endpoint]

  # Before the router, so preflight requests do not reach it.
  plug Corsica, LoyaltyEngineApi.Cors.corsica_options()

  plug Plug.Parsers,
    parsers: [:json],
    pass: ["*/*"],
    json_decoder: Phoenix.json_library()

  plug Plug.Head
  plug LoyaltyEngineApi.Router
end
