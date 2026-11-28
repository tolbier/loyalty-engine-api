# Shared configuration of every application in the umbrella.
import Config

# Configure Mix tasks and generators
config :loyalty_engine,
  ecto_repos: [LoyaltyEngine.Repo]

config :loyalty_engine_api, generators: [context_app: :loyalty_engine]

# Configures the endpoint
config :loyalty_engine_api, LoyaltyEngineApi.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [formats: [json: LoyaltyEngineApi.ErrorJSON]],
  pubsub_server: LoyaltyEngine.PubSub

# Configure Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
