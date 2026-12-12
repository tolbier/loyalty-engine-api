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

port = read_port.("PORT", "4000")
config :loyalty_engine_api, LoyaltyEngineApi.Endpoint, http: [port: port]

# The demo receiver (D62), every partner's endpoint until it sets its own: the
# public host in production, and the local server elsewhere, whose plain http
# only development and tests accept.
demo_receiver_base =
  if config_env() == :prod,
    do: "https://" <> System.get_env("PHX_HOST", "example.com"),
    else: "http://localhost:#{port}"

config :loyalty_engine, LoyaltyEngine.Webhooks,
  demo_receiver_url: demo_receiver_base <> "/api/demo/webhook-receiver/{partner_id}",
  allow_local_http: config_env() != :prod

# An allowed CORS origin is exact: http or https, a host, and an optional port,
# without a path. Wildcards are not allowed.
valid_origin? = fn origin ->
  case URI.parse(origin) do
    %URI{scheme: scheme, host: host, port: port, path: nil, query: nil, fragment: nil}
    when scheme in ["http", "https"] and is_binary(host) and host != "" and port in 1..65_535 ->
      true

    _invalid ->
      false
  end
end

# Reads a comma-separated list of CORS origins, using the default only when the
# variable is unset. An empty value allows no origin.
read_origins = fn variable, default ->
  origins =
    case System.get_env(variable, default) do
      "" -> []
      value -> value |> String.split(",") |> Enum.map(&String.trim/1)
    end

  if Enum.all?(origins, valid_origin?) do
    origins
  else
    raise "environment variable #{variable} must be a comma-separated list of origins " <>
            "such as https://app.example.com, without paths or wildcards"
  end
end

# Tests use fixed values for settings that only tune behavior, whatever the
# shell defines, so a developer's .envrc cannot change their results. The PG*
# variables are still read, because tests need the local database.
{allowed_origins, readiness_time_limit_ms} =
  if config_env() == :test do
    {["https://client.test"], 2_000}
  else
    {read_origins.("CORS_ALLOWED_ORIGINS", ""),
     read_integer.("HEALTH_CHECK_TIMEOUT_MS", "2000", &(&1 > 0), "a positive integer")}
  end

config :loyalty_engine_api, LoyaltyEngineApi.Cors, allowed_origins: allowed_origins

config :loyalty_engine, LoyaltyEngine.Health, readiness_time_limit_ms: readiness_time_limit_ms

# Page sizes of every paginated collection (D18). The default size cannot exceed
# the maximum.
{page_default_size, page_max_size} =
  if config_env() == :test do
    {20, 100}
  else
    max_size = read_integer.("PAGE_MAX_SIZE", "100", &(&1 > 0), "a positive integer")

    default_size =
      read_integer.(
        "PAGE_DEFAULT_SIZE",
        "20",
        &(&1 in 1..max_size),
        "an integer between 1 and PAGE_MAX_SIZE"
      )

    {default_size, max_size}
  end

config :loyalty_engine, LoyaltyEngine.Infrastructure.Page,
  default_size: page_default_size,
  max_size: page_max_size

# Settings that only tune behavior (D70, docs/CONFIGURATION.md): a positive
# integer, in the unit its variable names. Tests use the defaults, whatever the
# shell defines.
read_tuning = fn variable, default ->
  if config_env() == :test,
    do: String.to_integer(default),
    else: read_integer.(variable, default, &(&1 > 0), "a positive integer")
end

minute_s = 60
day_s = 24 * 60 * minute_s

# How long each sign-in credential works (D42, D51, D67), in seconds.
config :loyalty_engine, LoyaltyEngine.Identity,
  sign_in_link_validity_s: read_tuning.("SIGN_IN_LINK_VALIDITY_MINUTES", "15") * minute_s,
  invitation_validity_s: read_tuning.("INVITATION_VALIDITY_DAYS", "7") * day_s,
  session_validity_s: read_tuning.("SESSION_VALIDITY_DAYS", "60") * day_s,
  email_verification_validity_s:
    read_tuning.("EMAIL_VERIFICATION_VALIDITY_MINUTES", "15") * minute_s

# The limits of the requests for links, per client address and per email, in a
# window of milliseconds (D42).
config :loyalty_engine_api, LoyaltyEngineApi.Sessions.Throttle,
  window_ms: read_tuning.("SIGN_IN_RATE_WINDOW_MINUTES", "60") * minute_s * 1_000,
  per_address: read_tuning.("SIGN_IN_RATE_PER_ADDRESS", "20"),
  per_email: read_tuning.("SIGN_IN_RATE_PER_EMAIL", "5")

# The limits of an uploaded file, and the pipeline's concurrency and batches
# (D68). The processors share the database pool with the requests.
config :loyalty_engine, LoyaltyEngine.Imports,
  max_bytes: read_tuning.("IMPORT_MAX_BYTES", "10000000"),
  max_lines: read_tuning.("IMPORT_MAX_LINES", "50000"),
  processors: read_tuning.("IMPORT_PROCESSORS", "4"),
  batch_size: read_tuning.("IMPORT_BATCH_SIZE", "100")

# The concurrent webhook deliveries, and how long finished delivery jobs stay
# (D62). Events and attempts outlive them.
config :loyalty_engine, Oban,
  queues: [webhooks: read_tuning.("WEBHOOK_CONCURRENCY", "10")],
  plugins: [
    {Oban.Plugins.Pruner, max_age: read_tuning.("WEBHOOK_JOB_RETENTION_DAYS", "7") * day_s}
  ]

# The header with the client's address behind a proxy, which the rate limits
# and the API keys' address ranges read: Fly.io's in production, and the
# peer's address when empty, as in development. Tests set it themselves.
client_ip_header =
  if config_env() == :test do
    nil
  else
    default_header = if config_env() == :prod, do: "fly-client-ip", else: ""

    case System.get_env("CLIENT_IP_HEADER", default_header) do
      "" ->
        nil

      header ->
        if header =~ ~r/\A[!#$%&'*+.^_`|~0-9A-Za-z-]+\z/,
          do: String.downcase(header),
          else: raise("environment variable CLIENT_IP_HEADER must be a header name or empty")
    end
  end

config :loyalty_engine_api, client_ip_header: client_ip_header

# The page of the web client that signs in with the token of an emailed link,
# which follows it in the fragment (D42), and the address that sends them. The
# page that verifies another email of a member is its sibling (D67).
{sign_in_url, mail_from} =
  case config_env() do
    :test ->
      {"https://app.test/sign-in", "sign-in@mail.test"}

    env ->
      default_url = if env == :prod, do: "", else: "http://localhost:5173/sign-in"

      {System.get_env("SIGN_IN_URL", default_url),
       System.get_env("MAIL_FROM", "sign-in@localhost")}
  end

# Whether the operators' permanent demo links sign in (D65): off unless
# DEMO_LINKS_ENABLED is true, and on in tests.
demo_links_enabled =
  config_env() == :test or System.get_env("DEMO_LINKS_ENABLED", "false") in ~w(true 1)

config :loyalty_engine, LoyaltyEngine.Identity,
  sign_in_url: sign_in_url,
  email_verification_url:
    if(sign_in_url == "", do: "", else: sign_in_url |> URI.merge("verify-email") |> to_string()),
  demo_links_enabled: demo_links_enabled

config :loyalty_engine, LoyaltyEngine.Infrastructure, mail_from: mail_from

# Local database connection. Production uses DATABASE_URL instead.
if config_env() in [:dev, :test] do
  config :loyalty_engine, LoyaltyEngine.Infrastructure.Repo,
    hostname: System.get_env("PGHOST", "localhost"),
    port: read_port.("PGPORT", "5432"),
    username: System.get_env("PGUSER", "postgres"),
    password: System.get_env("PGPASSWORD", "postgres")
end

# bin/requests runs the development server against a throwaway database (D41).
if config_env() == :dev do
  config :loyalty_engine, LoyaltyEngine.Infrastructure.Repo,
    database: System.get_env("DEV_DATABASE", "loyalty_engine_dev")
end

if config_env() == :prod do
  database_url =
    System.get_env("DATABASE_URL") ||
      raise """
      environment variable DATABASE_URL is missing.
      For example: ecto://USER:PASS@HOST/DATABASE
      """

  maybe_ipv6 = if System.get_env("ECTO_IPV6") in ~w(true 1), do: [:inet6], else: []

  # Production connects with TLS, verifying the server certificate and host.
  # Query parameters of the URL, such as Neon's sslmode, are dropped because
  # Ecto would pass them to Postgrex as options it does not accept.
  config :loyalty_engine, LoyaltyEngine.Infrastructure.Repo,
    url: database_url |> URI.parse() |> Map.put(:query, nil) |> URI.to_string(),
    ssl: true,
    pool_size: read_integer.("POOL_SIZE", "10", &(&1 > 0), "a positive integer"),
    socket_options: maybe_ipv6

  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  if sign_in_url == "" do
    raise "environment variable SIGN_IN_URL is missing, such as https://app.example.com/sign-in"
  end

  # Resend sends the emails; its key is a Fly.io secret.
  config :loyalty_engine, LoyaltyEngine.Infrastructure.Mailer,
    adapter: Swoosh.Adapters.Resend,
    api_key:
      System.get_env("RESEND_API_KEY") ||
        raise("environment variable RESEND_API_KEY is missing")

  config :swoosh, local: false

  # The key that encrypts the partners' webhook secrets (D62), a Fly.io secret:
  # 32 random bytes in Base64, such as `openssl rand -base64 32` prints.
  webhook_encryption_key =
    with value when is_binary(value) <- System.get_env("WEBHOOK_ENCRYPTION_KEY"),
         {:ok, key} when byte_size(key) == 32 <- Base.decode64(value) do
      key
    else
      _missing_or_invalid ->
        raise "environment variable WEBHOOK_ENCRYPTION_KEY must hold 32 bytes in Base64"
    end

  config :loyalty_engine, LoyaltyEngine.Infrastructure.EncryptedBinary,
    key: webhook_encryption_key

  # The public host behind the platform's HTTPS proxy, used in generated URLs.
  host = System.get_env("PHX_HOST", "example.com")

  config :loyalty_engine_api, LoyaltyEngineApi.Endpoint,
    url: [host: host, port: 443, scheme: "https"],
    # Binds every IPv4 and IPv6 interface. A release starts the server itself.
    http: [ip: {0, 0, 0, 0, 0, 0, 0, 0}],
    server: true,
    secret_key_base: secret_key_base
end
