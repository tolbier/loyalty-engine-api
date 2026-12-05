import Config

config :loyalty_engine_api, LoyaltyEngineApi.Endpoint, url: [host: "example.com", port: 80]

# Redirects to HTTPS and sets HSTS. It must be set at compile time.
config :loyalty_engine_api, LoyaltyEngineApi.Endpoint,
  force_ssl: [rewrite_on: [:x_forwarded_proto], exclude: [hosts: ["localhost", "127.0.0.1"]]]

# Fly.io's proxy sets the client address in this header, used by rate limits.
config :loyalty_engine_api, client_ip_header: "fly-client-ip"

# Do not print debug messages in production
config :logger, level: :info
