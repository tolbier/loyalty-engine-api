defmodule LoyaltyEngineApi.Operator.Summary.Controller do
  @moduledoc """
  The operator's summary of the platform (D53): the number of partners and
  members, and the net points of every program, named with its partner,
  composed from `Partners`, `Members`, and `Ledger` in one request.
  """

  use LoyaltyEngineApi, :controller
  use OpenApiSpex.ControllerSpecs

  alias LoyaltyEngine.Ledger
  alias LoyaltyEngine.Members
  alias LoyaltyEngine.Partners
  alias LoyaltyEngineApi.JsonApi.OpenApiSchema
  alias LoyaltyEngineApi.JsonApi.Query
  alias LoyaltyEngineApi.JsonApi.Response
  alias LoyaltyEngineApi.Operator.OpenApi
  alias LoyaltyEngineApi.Operator.Summary.JSON

  tags(["Operator"])

  operation(:show,
    operation_id: "getPlatformSummary",
    summary: "Summarize the platform",
    description:
      "The number of partners and members, each member counted once, and the net points " <>
        "earned, redeemed, and outstanding of every program, with its partner. A partner's " <>
        "own activity is `getActivity` with `X-Partner-Id`. Operators only.",
    security: OpenApiSchema.security(),
    responses:
      [{200, OpenApiSchema.response("The platform's summary", OpenApi.PlatformSummaryDocument)}] ++
        OpenApiSchema.errors([400, 401, 403, 406])
  )

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, _params) do
    case Query.none(conn.query_params) do
      :ok -> Response.send_document(conn, 200, JSON.show(summary()))
      {:error, reason} -> Response.send_common_error(conn, reason)
    end
  end

  defp summary do
    programs = Ledger.summarize_platform()
    partners = programs |> Enum.map(& &1.program.partner_id) |> Partners.list_partners_by_ids()

    %{
      partner_count: Partners.count_partners(),
      member_count: Members.count_members(),
      programs:
        Enum.map(programs, &Map.put(&1, :partner, Map.fetch!(partners, &1.program.partner_id)))
    }
  end
end
