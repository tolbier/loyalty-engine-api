# Shared configuration of every application in the umbrella.
import Config

# Configure Mix tasks and generators
config :loyalty_engine,
  ecto_repos: [LoyaltyEngine.Infrastructure.Repo]

config :loyalty_engine_api, generators: [context_app: :loyalty_engine]

# Adapters of the domain ports.
config :loyalty_engine, LoyaltyEngine.Health,
  database_checker: LoyaltyEngine.Health.Adapters.Ecto.DatabaseProbe

# One key per port, so a port can move to another adapter here alone (D38).
config :loyalty_engine, LoyaltyEngine.Members,
  member_enroller: LoyaltyEngine.Members.Adapters.Ecto.MemberStore,
  member_directory: LoyaltyEngine.Members.Adapters.Ecto.MemberStore,
  member_catalog: LoyaltyEngine.Members.Adapters.Ecto.MemberStore,
  enrolment_notifier: LoyaltyEngine.Members.Adapters.Swoosh.EnrolmentMailer

config :loyalty_engine, LoyaltyEngine.Partners,
  partner_registrar: LoyaltyEngine.Partners.Adapters.Ecto.PartnerStore,
  partner_fetcher: LoyaltyEngine.Partners.Adapters.Ecto.PartnerStore,
  partner_catalog: LoyaltyEngine.Partners.Adapters.Ecto.PartnerStore

config :loyalty_engine, LoyaltyEngine.Ledger,
  program_creator: LoyaltyEngine.Ledger.Adapters.Ecto.ProgramStore,
  program_lister: LoyaltyEngine.Ledger.Adapters.Ecto.ProgramStore,
  program_overview: LoyaltyEngine.Ledger.Adapters.Ecto.ProgramStore,
  wallet_overview: LoyaltyEngine.Ledger.Adapters.Ecto.WalletStore,
  wallet_opener: LoyaltyEngine.Ledger.Adapters.Ecto.WalletStore,
  wallet_fetcher: LoyaltyEngine.Ledger.Adapters.Ecto.WalletStore,
  wallet_lister: LoyaltyEngine.Ledger.Adapters.Ecto.WalletStore,
  points_earner: LoyaltyEngine.Ledger.Adapters.Ecto.LedgerStore,
  points_redeemer: LoyaltyEngine.Ledger.Adapters.Ecto.LedgerStore,
  transaction_reverser: LoyaltyEngine.Ledger.Adapters.Ecto.LedgerStore,
  transaction_fetcher: LoyaltyEngine.Ledger.Adapters.Ecto.LedgerStore,
  transaction_lister: LoyaltyEngine.Ledger.Adapters.Ecto.LedgerStore,
  activity_summarizer: LoyaltyEngine.Ledger.Adapters.Ecto.LedgerStore,
  platform_summarizer: LoyaltyEngine.Ledger.Adapters.Ecto.LedgerStore,
  ledger_reconciler: LoyaltyEngine.Ledger.Adapters.Ecto.LedgerStore

config :loyalty_engine, LoyaltyEngine.Identity,
  user_registrar: LoyaltyEngine.Identity.Adapters.Ecto.UserStore,
  user_finder: LoyaltyEngine.Identity.Adapters.Ecto.UserStore,
  sign_in_link_storer: LoyaltyEngine.Identity.Adapters.Ecto.SignInLinkStore,
  session_storer: LoyaltyEngine.Identity.Adapters.Ecto.SessionStore,
  personal_token_storer: LoyaltyEngine.Identity.Adapters.Ecto.PersonalTokenStore,
  api_key_manager: LoyaltyEngine.Identity.Adapters.Ecto.ApiKeyStore,
  api_key_verifier: LoyaltyEngine.Identity.Adapters.Ecto.ApiKeyStore,
  sign_in_link_sender: LoyaltyEngine.Identity.Adapters.Swoosh.SignInMailer

# Sign-in and enrolment emails (D42, D46): the local mailbox in development, the test adapter in
# the tests, and Resend in production, configured in runtime.exs.
config :loyalty_engine, LoyaltyEngine.Infrastructure.Mailer, adapter: Swoosh.Adapters.Local

config :swoosh, api_client: Swoosh.ApiClient.Req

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
