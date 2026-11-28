import Config

# Runs in every environment, including releases, after compilation and before
# the system starts. Compile-time configuration does not belong here.

# Reads a whole integer from an environment variable, using the default only
# when the variable is unset. The error names the variable and what it expects,
# and never includes the value.
read_integer = fn variable, default, valid?, expected ->
  with {value, ""} <- Integer.parse(System.get_env(variable, default)),
       true <- valid?.(value) do
    value
  else
    _invalid -> raise "environment variable #{variable} must be #{expected}"
  end
end

read_port = fn variable, default ->
  read_integer.(variable, default, &(&1 in 1..65_535), "an integer between 1 and 65535")
end

config :loyalty_engine_api, LoyaltyEngineApi.Endpoint, http: [port: read_port.("PORT", "4000")]

config :loyalty_engine, LoyaltyEngine.Health,
  readiness_time_limit_ms:
    read_integer.("HEALTH_CHECK_TIMEOUT_MS", "2000", &(&1 > 0), "a positive integer")

# Local database connection. Production uses DATABASE_URL instead.
if config_env() in [:dev, :test] do
  config :loyalty_engine, LoyaltyEngine.Infrastructure.Repo,
    hostname: System.get_env("PGHOST", "localhost"),
    port: read_port.("PGPORT", "5432"),
    username: System.get_env("PGUSER", "postgres"),
    password: System.get_env("PGPASSWORD", "postgres")
end

if config_env() == :prod do
  database_url =
    System.get_env("DATABASE_URL") ||
      raise """
      environment variable DATABASE_URL is missing.
      For example: ecto://USER:PASS@HOST/DATABASE
      """

  maybe_ipv6 = if System.get_env("ECTO_IPV6") in ~w(true 1), do: [:inet6], else: []

  config :loyalty_engine, LoyaltyEngine.Infrastructure.Repo,
    url: database_url,
    pool_size: read_integer.("POOL_SIZE", "10", &(&1 > 0), "a positive integer"),
    socket_options: maybe_ipv6

  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  config :loyalty_engine_api, LoyaltyEngineApi.Endpoint,
    # Binds every IPv4 and IPv6 interface.
    http: [ip: {0, 0, 0, 0, 0, 0, 0, 0}],
    secret_key_base: secret_key_base
end
