defmodule LoyaltyEngineApi.Activity.Controller do
  @moduledoc """
  Activity endpoint: the summary of the caller's partner for its dashboard
  (D50), composed from `Members` and `Ledger` in one request.
  """

  use LoyaltyEngineApi, :controller
  use OpenApiSpex.ControllerSpecs

  alias LoyaltyEngine.Ledger
  alias LoyaltyEngine.Members
  alias LoyaltyEngineApi.Activity.JSON
  alias LoyaltyEngineApi.Activity.OpenApi
  alias LoyaltyEngineApi.JsonApi.OpenApiSchema
  alias LoyaltyEngineApi.JsonApi.Query
  alias LoyaltyEngineApi.JsonApi.Response

  tags(["Activity"])

  operation(:show,
    operation_id: "getActivity",
    summary: "Summarize the partner's activity",
    description:
      "The partner's number of members, the net points earned, redeemed, and outstanding " <>
        "of each program, and its 10 latest transactions, newest first.",
    parameters: [OpenApiSchema.partner_parameter()],
    security: OpenApiSchema.security(),
    responses:
      [{200, OpenApiSchema.response("The partner's activity", OpenApi.ActivityDocument)}] ++
        OpenApiSchema.errors([400, 401, 403, 404, 406])
  )

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, _params) do
    case Query.none(conn.query_params) do
      :ok -> Response.send_document(conn, 200, JSON.show(activity(conn.assigns.partner_id)))
      {:error, reason} -> Response.send_common_error(conn, reason)
    end
  end

  defp activity(partner_id) do
    %{^partner_id => member_count} = Members.count_enrolments_by_partners([partner_id])

    partner_id
    |> Ledger.summarize_activity()
    |> Map.merge(%{partner_id: partner_id, member_count: member_count})
  end
end
