import Config

# Configure your database. The connection and the database name are set in
# config/runtime.exs.
config :loyalty_engine, LoyaltyEngine.Infrastructure.Repo,
  stacktrace: true,
  pool_size: 10

# For development, we enable code reloading. Debug error pages stay disabled so
# errors are rendered as in the other environments.
config :loyalty_engine_api, LoyaltyEngineApi.Endpoint,
  # Loopback only: other machines cannot reach the development server.
  http: [ip: {127, 0, 0, 1}],
  check_origin: false,
  code_reloader: true,
  debug_errors: false,
  # Local use only. Never reuse this value in production.
  secret_key_base: "Db9LYBwm1PZoJ63PGtrCyKWP7j8eLwbETAsHnImocRXKypmC+x3s3D+vbDZ7Rp7z"

# Do not include metadata nor timestamps in development logs
config :logger, :default_formatter, format: "[$level] $message\n"

# Initialize plugs at runtime for faster development compilation
config :phoenix, :plug_init_mode, :runtime

# Set a higher stacktrace during development. Avoid configuring such
# in production as building large stacktraces may be expensive.
config :phoenix, :stacktrace_depth, 20

# Serves the local mailbox of the sign-in emails at /dev/mailbox.
config :loyalty_engine_api, dev_routes: true
