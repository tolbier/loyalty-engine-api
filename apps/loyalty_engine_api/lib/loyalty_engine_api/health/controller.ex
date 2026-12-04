defmodule LoyaltyEngineApi.Health.Controller do
  @moduledoc """
  Readiness health endpoint. It translates the result of
  `LoyaltyEngine.Health.check_readiness/0` into a JSON:API document.
  """

  use LoyaltyEngineApi, :controller
  use OpenApiSpex.ControllerSpecs

  alias LoyaltyEngine.Health
  alias LoyaltyEngineApi.Health.OpenApi
  alias LoyaltyEngineApi.JsonApi.Error
  alias LoyaltyEngineApi.JsonApi.OpenApiSchema
  alias LoyaltyEngineApi.JsonApi.Response

  tags(["Health"])

  operation(:show,
    operation_id: "checkReadiness",
    summary: "Check readiness",
    description: "Answers `200` when the database answers, and `503` otherwise.",
    responses:
      [{200, OpenApiSchema.response("The service is ready", OpenApi.Readiness)}] ++
        OpenApiSchema.errors([406, 503])
  )

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, _params) do
    conn
    |> put_resp_header("cache-control", "no-store")
    |> respond(Health.check_readiness())
  end

  defp respond(conn, :ok), do: Response.send_document(conn, 200, %{meta: %{status: "ok"}})

  defp respond(conn, {:error, :unavailable}) do
    Response.send_errors(conn, 503, [Error.new(503, code: "service_unavailable")])
  end
end
