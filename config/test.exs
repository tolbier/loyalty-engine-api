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

# Tests replace port adapters with Mox doubles, defined in the domain test
# support. A test that needs a real adapter uses Mox.stub_with/2.
config :loyalty_engine, LoyaltyEngine.Health,
  database_checker: LoyaltyEngine.Health.DatabaseCheckerMock

config :loyalty_engine, LoyaltyEngine.Accounts,
  member_registrar: LoyaltyEngine.Accounts.MemberRegistrarMock,
  member_lister: LoyaltyEngine.Accounts.MemberListerMock,
  member_fetcher: LoyaltyEngine.Accounts.MemberFetcherMock

config :loyalty_engine, LoyaltyEngine.Loyalty,
  wallet_opener: LoyaltyEngine.Loyalty.WalletOpenerMock,
  wallet_fetcher: LoyaltyEngine.Loyalty.WalletFetcherMock,
  wallet_lister: LoyaltyEngine.Loyalty.WalletListerMock

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Sort query params output of verified routes for robust url comparisons
config :phoenix,
  sort_verified_routes_query_params: true
