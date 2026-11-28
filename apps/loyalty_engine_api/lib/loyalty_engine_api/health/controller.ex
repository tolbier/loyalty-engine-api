defmodule LoyaltyEngineApi.Health.Controller do
  @moduledoc """
  Readiness health endpoint. It translates the result of
  `LoyaltyEngine.Health.check_readiness/0` into a JSON:API document.
  """

  use LoyaltyEngineApi, :controller

  alias LoyaltyEngine.Health

  # JSON:API forbids media type parameters such as charset.
  @json_api_media_type "application/vnd.api+json"

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, _params) do
    conn
    |> put_resp_content_type(@json_api_media_type, nil)
    |> put_resp_header("cache-control", "no-store")
    |> respond(Health.check_readiness())
  end

  defp respond(conn, :ok), do: json(conn, %{meta: %{status: "ok"}})

  defp respond(conn, {:error, :unavailable}) do
    conn
    |> put_status(:service_unavailable)
    |> json(%{errors: [%{status: "503", code: "service_unavailable"}]})
  end
end
