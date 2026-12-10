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

  # A stand-in for a partner's server, outside the API (step 8.5).
  plug LoyaltyEngineApi.DemoReceiver

  # Before the parsers, so a body that is not JSON:API is rejected undecoded. An
  # import's body is its file, which the parsers pass to the controller (D68).
  plug LoyaltyEngineApi.JsonApi.ContentType,
    exceptions: %{{"POST", "/api/v1/imports"} => "application/jsonl"}

  plug Plug.Parsers,
    parsers: [:json],
    pass: ["*/*"],
    json_decoder: Phoenix.json_library()

  plug Plug.Head
  plug LoyaltyEngineApi.Router
end
