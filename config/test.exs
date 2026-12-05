import Config

# Configure your database. The connection is set in config/runtime.exs.
# MIX_TEST_PARTITION separates databases when tests run in partitions.
config :loyalty_engine, LoyaltyEngine.Infrastructure.Repo,
  database: "loyalty_engine_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

# Tests do not start an HTTP server.
config :loyalty_engine_api, LoyaltyEngineApi.Endpoint,
  http: [ip: {127, 0, 0, 1}],
  # Local use only. Never reuse this value in production.
  secret_key_base: "pAhFsmy2VEn272ZBijQRDLvhEsS6Ig+9zEC4oFGXcxWyqCzaq+YoZjy1e+9zBhPK",
  server: false

# Tests replace each port's adapter with its Mox double, defined in the domain
# test support. A test that needs a real adapter uses
# LoyaltyEngine.PortDoubles.stub_with_adapter/1.
config :loyalty_engine, LoyaltyEngine.Health,
  database_checker: LoyaltyEngine.Health.DatabaseCheckerMock

config :loyalty_engine, LoyaltyEngine.Members,
  member_enroller: LoyaltyEngine.Members.MemberEnrollerMock,
  member_directory: LoyaltyEngine.Members.MemberDirectoryMock,
  member_catalog: LoyaltyEngine.Members.MemberCatalogMock,
  enrolment_notifier: LoyaltyEngine.Members.EnrolmentNotifierMock

config :loyalty_engine, LoyaltyEngine.Partners,
  partner_registrar: LoyaltyEngine.Partners.PartnerRegistrarMock,
  partner_fetcher: LoyaltyEngine.Partners.PartnerFetcherMock,
  partner_catalog: LoyaltyEngine.Partners.PartnerCatalogMock

config :loyalty_engine, LoyaltyEngine.Ledger,
  program_creator: LoyaltyEngine.Ledger.ProgramCreatorMock,
  program_lister: LoyaltyEngine.Ledger.ProgramListerMock,
  program_overview: LoyaltyEngine.Ledger.ProgramOverviewMock,
  wallet_overview: LoyaltyEngine.Ledger.WalletOverviewMock,
  wallet_opener: LoyaltyEngine.Ledger.WalletOpenerMock,
  wallet_fetcher: LoyaltyEngine.Ledger.WalletFetcherMock,
  wallet_lister: LoyaltyEngine.Ledger.WalletListerMock,
  points_earner: LoyaltyEngine.Ledger.PointsEarnerMock,
  points_redeemer: LoyaltyEngine.Ledger.PointsRedeemerMock,
  transaction_reverser: LoyaltyEngine.Ledger.TransactionReverserMock,
  transaction_fetcher: LoyaltyEngine.Ledger.TransactionFetcherMock,
  transaction_lister: LoyaltyEngine.Ledger.TransactionListerMock,
  activity_summarizer: LoyaltyEngine.Ledger.ActivitySummarizerMock,
  platform_summarizer: LoyaltyEngine.Ledger.PlatformSummarizerMock,
  ledger_reconciler: LoyaltyEngine.Ledger.LedgerReconcilerMock

config :loyalty_engine, LoyaltyEngine.Identity,
  user_registrar: LoyaltyEngine.Identity.UserRegistrarMock,
  user_finder: LoyaltyEngine.Identity.UserFinderMock,
  sign_in_link_storer: LoyaltyEngine.Identity.SignInLinkStorerMock,
  session_storer: LoyaltyEngine.Identity.SessionStorerMock,
  personal_token_storer: LoyaltyEngine.Identity.PersonalTokenStorerMock,
  api_key_manager: LoyaltyEngine.Identity.ApiKeyManagerMock,
  api_key_verifier: LoyaltyEngine.Identity.ApiKeyVerifierMock,
  sign_in_link_sender: LoyaltyEngine.Identity.SignInLinkSenderMock

config :loyalty_engine, LoyaltyEngine.Infrastructure.Mailer, adapter: Swoosh.Adapters.Test

# The tests send no email over HTTP and keep no local mailbox.
config :swoosh, api_client: false, local: false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Sort query params output of verified routes for robust url comparisons
config :phoenix,
  sort_verified_routes_query_params: true
