defmodule LoyaltyEngineApi.Operator.Members.Controller do
  @moduledoc """
  The operator's view of every member (D49): each with all their enrolments
  and their wallets across every partner's programs.
  """

  use LoyaltyEngineApi, :controller
  use OpenApiSpex.ControllerSpecs

  alias LoyaltyEngine.Ledger
  alias LoyaltyEngine.Members
  alias LoyaltyEngine.Partners
  alias LoyaltyEngineApi.JsonApi.OpenApiSchema
  alias LoyaltyEngineApi.JsonApi.Query
  alias LoyaltyEngineApi.JsonApi.Response
  alias LoyaltyEngineApi.Operator.Members.JSON
  alias LoyaltyEngineApi.Operator.OpenApi

  tags(["Operator"])

  operation(:index,
    operation_id: "listAllMembers",
    summary: "List every member",
    description:
      "Every member, with their enrolments and their wallets across every program; with " <>
        "`filter[email]`, those whose email contains the text, in any case; with " <>
        "`filter[partner]`, those the partner enrolled, alone or with the email. The " <>
        "pagination links keep the filters. Operators only.",
    parameters: [
      {:"filter[email]",
       [in: :query, description: "A part of the member's email, in any case", type: :string]},
      {:"filter[partner]",
       [
         in: :query,
         description: "A partner's public id",
         schema: %OpenApiSpex.Schema{type: :string, format: :uuid}
       ]}
      | OpenApiSchema.page_parameters()
    ],
    security: OpenApiSchema.security(),
    responses:
      [
        {200,
         OpenApiSchema.response("A page of members and their wallets", OpenApi.MemberCollection)}
      ] ++
        OpenApiSchema.errors([400, 401, 403, 406])
  )

  operation(:show,
    operation_id: "getAnyMember",
    summary: "Get any member",
    description:
      "A member, with their enrolments and their wallets across every program. Operators only.",
    parameters: [OpenApiSchema.id_parameter(:id, "The member's public id")],
    security: OpenApiSchema.security(),
    responses:
      [{200, OpenApiSchema.response("The member and their wallets", OpenApi.MemberDocument)}] ++
        OpenApiSchema.errors([400, 401, 403, 404, 406])
  )

  @spec index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def index(conn, _params) do
    with {:ok, page, filter} <- Query.page_and_filter(conn.query_params, [:email, :partner]),
         {:ok, listing} <- Members.list_all_members(page, member_filter(filter)) do
      Response.send_document(conn, 200, JSON.index(listing, details(listing.entries), filter))
    else
      {:error, reason} -> Response.send_common_error(conn, reason)
    end
  end

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, %{"id" => id}) do
    with :ok <- Query.none(conn.query_params),
         {:ok, member} <- Members.fetch_any_member(id) do
      Response.send_document(conn, 200, JSON.show(member, details([member])))
    else
      {:error, reason} -> Response.send_common_error(conn, reason)
    end
  end

  defp member_filter(filter) do
    case Map.pop(filter, :partner) do
      {nil, filter} -> filter
      {partner_id, filter} -> Map.put(filter, :partner_id, partner_id)
    end
  end

  defp details(members) do
    partner_ids = for member <- members, enrolment <- member.enrolments, do: enrolment.partner_id

    %{
      wallets: members |> Enum.map(& &1.public_id) |> Ledger.list_wallets_in_every_program(),
      partner_names:
        partner_ids |> Partners.list_partners_by_ids() |> Map.new(fn {id, p} -> {id, p.name} end)
    }
  end
end
