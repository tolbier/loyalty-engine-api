defmodule LoyaltyEngineApi.Operator.AuditEntries.Controller do
  @moduledoc """
  The operator's view of the audit log (D57): who did what, for which
  partner, and when, newest first, optionally for one partner.
  """

  use LoyaltyEngineApi, :controller
  use OpenApiSpex.ControllerSpecs

  alias LoyaltyEngine.Audit
  alias LoyaltyEngine.Partners
  alias LoyaltyEngineApi.JsonApi.OpenApiSchema
  alias LoyaltyEngineApi.JsonApi.Query
  alias LoyaltyEngineApi.JsonApi.Response
  alias LoyaltyEngineApi.Operator.AuditEntries.JSON
  alias LoyaltyEngineApi.Operator.OpenApi

  tags(["Operator"])

  operation(:index,
    operation_id: "listAuditEntries",
    summary: "List the audit log",
    description:
      "Every action that changed state, newest first: who did it, a user or an API key, " <>
        "for which partner, on which subject, and when. With `filter[partner]`, only that " <>
        "partner's; the pagination links keep the filter. Operators only.",
    parameters: [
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
      [{200, OpenApiSchema.response("A page of audit entries", OpenApi.AuditEntryCollection)}] ++
        OpenApiSchema.errors([400, 401, 403, 406])
  )

  @spec index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def index(conn, _params) do
    with {:ok, page, filter} <- Query.page_and_filter(conn.query_params, :partner),
         {:ok, listing} <- Audit.list_entries(page, partner_filter(filter)) do
      Response.send_document(
        conn,
        200,
        JSON.index(listing, partner_names(listing.entries), filter)
      )
    else
      {:error, reason} -> Response.send_common_error(conn, reason)
    end
  end

  defp partner_filter(%{partner: partner_id}), do: %{partner_id: partner_id}
  defp partner_filter(_filter), do: %{}

  defp partner_names(entries) do
    entries
    |> Enum.map(& &1.partner_id)
    |> Enum.reject(&is_nil/1)
    |> Partners.list_partners_by_ids()
    |> Map.new(fn {id, partner} -> {id, partner.name} end)
  end
end
