defmodule LoyaltyEngineApi.Settings.Controller do
  @moduledoc """
  Settings endpoint: the API's limits in force (D71), which every client must
  respect, for any authenticated caller. It describes the platform, not the
  caller, so it needs no partner.
  """

  use LoyaltyEngineApi, :controller
  use OpenApiSpex.ControllerSpecs

  alias LoyaltyEngine.Settings
  alias LoyaltyEngineApi.JsonApi.OpenApiSchema
  alias LoyaltyEngineApi.JsonApi.Query
  alias LoyaltyEngineApi.JsonApi.Response
  alias LoyaltyEngineApi.Settings.JSON
  alias LoyaltyEngineApi.Settings.OpenApi

  tags(["Settings"])

  operation(:show,
    operation_id: "getSettings",
    summary: "Read the API's limits in force",
    description: """
    The limits that the API applies now, configured ones included, so a client
    adapts to them rather than hard-coding them: how webhooks are delivered and
    signed, the size of an import file, the page sizes, a movement's largest
    amount, and the most address ranges of an API key. They are the same for
    every caller, and change only when the platform's configuration does.
    """,
    security: OpenApiSchema.security(),
    responses:
      [{200, OpenApiSchema.response("The limits in force", OpenApi.SettingsDocument)}] ++
        OpenApiSchema.errors([400, 401, 403, 406])
  )

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, _params) do
    case Query.none(conn.query_params) do
      :ok -> Response.send_document(conn, 200, JSON.show(Settings.current()))
      {:error, reason} -> Response.send_common_error(conn, reason)
    end
  end
end
