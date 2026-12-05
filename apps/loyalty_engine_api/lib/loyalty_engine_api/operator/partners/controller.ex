defmodule LoyaltyEngineApi.Operator.Partners.Controller do
  @moduledoc """
  The operator's view of every partner (D49): each with its programs and the
  number of members it enrolled.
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
  alias LoyaltyEngineApi.Operator.Partners.JSON

  tags(["Operator"])

  operation(:index,
    operation_id: "listAllPartners",
    summary: "List every partner",
    description: "Every partner, with its programs and number of members. Operators only.",
    parameters: OpenApiSchema.page_parameters(),
    security: OpenApiSchema.security(),
    responses:
      [
        {200,
         OpenApiSchema.response(
           "A page of partners and their programs",
           OpenApi.PartnerCollection
         )}
      ] ++
        OpenApiSchema.errors([400, 401, 403, 406])
  )

  operation(:show,
    operation_id: "getAnyPartner",
    summary: "Get any partner",
    description: "A partner, with its programs and number of members. Operators only.",
    parameters: [OpenApiSchema.id_parameter(:id, "The partner's public id")],
    security: OpenApiSchema.security(),
    responses:
      [{200, OpenApiSchema.response("The partner and its programs", OpenApi.PartnerDocument)}] ++
        OpenApiSchema.errors([400, 401, 403, 404, 406])
  )

  @spec index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def index(conn, _params) do
    with {:ok, page} <- Query.page(conn.query_params),
         {:ok, listing} <- Partners.list_partners(page) do
      Response.send_document(conn, 200, JSON.index(listing, details(listing.entries)))
    else
      {:error, reason} -> Response.send_common_error(conn, reason)
    end
  end

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, %{"id" => id}) do
    with :ok <- Query.none(conn.query_params),
         {:ok, partner} <- Partners.fetch_partner(id) do
      Response.send_document(conn, 200, JSON.show(partner, details([partner])))
    else
      {:error, reason} -> Response.send_common_error(conn, reason)
    end
  end

  defp details(partners) do
    ids = Enum.map(partners, & &1.public_id)

    %{
      programs: Ledger.list_programs_by_partners(ids),
      member_counts: Members.count_enrolments_by_partners(ids)
    }
  end
end
