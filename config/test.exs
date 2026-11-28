import Config

# Configure your database. The connection is set in config/runtime.exs.
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :loyalty_engine, LoyaltyEngine.Repo,
  database: "loyalty_engine_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :loyalty_engine_api, LoyaltyEngineApi.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  # Local use only. Never reuse this value in production.
  secret_key_base: "pAhFsmy2VEn272ZBijQRDLvhEsS6Ig+9zEC4oFGXcxWyqCzaq+YoZjy1e+9zBhPK",
  server: false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Sort query params output of verified routes for robust url comparisons
config :phoenix,
  sort_verified_routes_query_params: true
