defmodule LoyaltyEngineApi.Cors do
  @moduledoc """
  CORS policy of the endpoint, applied by `Corsica` before the router.

  Allowed origins come from `CORS_ALLOWED_ORIGINS` and are read on each request,
  so they are not fixed at compile time. Allowed origins may use `GET`,
  `POST`, `PUT`, `PATCH` (D47, step 11.11), and `DELETE`, send the `Accept`, `Content-Type`, `Idempotency-Key`,
  `X-CSRF-Token`, and `X-Partner-Id` (D52) headers, and make preflight
  requests. They may send
  credentials, the session cookie (D42), so an allowed origin is always exact,
  never a wildcard. Browsers do not send bearer tokens, so `Authorization` is
  not allowed.
  """

  @doc "Options for the `Corsica` plug."
  @spec corsica_options() :: keyword()
  def corsica_options do
    [
      origins: {__MODULE__, :allowed_origin?, []},
      allow_methods: ["GET", "POST", "PUT", "PATCH", "DELETE"],
      allow_headers: ["accept", "content-type", "idempotency-key", "x-csrf-token", "x-partner-id"],
      allow_credentials: true
    ]
  end

  @doc "Whether `origin` is one of the configured allowed origins."
  @spec allowed_origin?(Plug.Conn.t(), String.t()) :: boolean()
  def allowed_origin?(_conn, origin), do: origin in allowed_origins()

  defp allowed_origins do
    :loyalty_engine_api
    |> Application.fetch_env!(__MODULE__)
    |> Keyword.fetch!(:allowed_origins)
  end
end
