defmodule LoyaltyEngineApi.Cors do
  @moduledoc """
  CORS policy of the endpoint, applied by `Corsica` before the router.

  Allowed origins come from `CORS_ALLOWED_ORIGINS` and are read on each request,
  so they are not fixed at compile time. Allowed origins may use `GET` and
  `POST`, send the `Accept`, `Content-Type`, and `Idempotency-Key` headers,
  and make preflight requests. They may send credentials, such as the session
  cookie of step 7.5, so an allowed origin is always exact, never a wildcard.
  """

  @doc "Options for the `Corsica` plug."
  @spec corsica_options() :: keyword()
  def corsica_options do
    [
      origins: {__MODULE__, :allowed_origin?, []},
      allow_methods: ["GET", "POST"],
      allow_headers: ["accept", "content-type", "idempotency-key"],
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
