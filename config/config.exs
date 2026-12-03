# Shared configuration of every application in the umbrella.
import Config

# Configure Mix tasks and generators
config :loyalty_engine,
  ecto_repos: [LoyaltyEngine.Infrastructure.Repo]

config :loyalty_engine_api, generators: [context_app: :loyalty_engine]

# Adapters of the domain ports.
config :loyalty_engine, LoyaltyEngine.Health,
  database_checker: LoyaltyEngine.Health.Adapters.Ecto.DatabaseProbe

config :loyalty_engine, LoyaltyEngine.Members,
  member_store: LoyaltyEngine.Members.Adapters.Ecto.MemberStore

config :loyalty_engine, LoyaltyEngine.Ledger,
  wallet_store: LoyaltyEngine.Ledger.Adapters.Ecto.WalletStore,
  ledger_store: LoyaltyEngine.Ledger.Adapters.Ecto.LedgerStore

# Configures the endpoint
config :loyalty_engine_api, LoyaltyEngineApi.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [
      json: LoyaltyEngineApi.JsonApi.ErrorJSON,
      jsonapi: LoyaltyEngineApi.JsonApi.ErrorJSON
    ]
  ],
  pubsub_server: LoyaltyEngine.PubSub

# Configure Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# JSON:API media type. Changing MIME types requires `mix deps.compile mime --force`.
config :mime, :types, %{"application/vnd.api+json" => ["jsonapi"]}
config :phoenix_template, :format_encoders, jsonapi: Jason

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
