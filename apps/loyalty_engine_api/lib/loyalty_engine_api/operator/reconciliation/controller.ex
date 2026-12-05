defmodule LoyaltyEngineApi.Operator.Reconciliation.Controller do
  @moduledoc """
  The operator's reconciliation of the ledger (D34, D55): runs the read-only
  check of `Ledger.reconcile/0` and returns its discrepancies.
  """

  use LoyaltyEngineApi, :controller
  use OpenApiSpex.ControllerSpecs

  alias LoyaltyEngine.Ledger
  alias LoyaltyEngineApi.JsonApi.OpenApiSchema
  alias LoyaltyEngineApi.JsonApi.Query
  alias LoyaltyEngineApi.JsonApi.Response
  alias LoyaltyEngineApi.Operator.OpenApi
  alias LoyaltyEngineApi.Operator.Reconciliation.JSON

  tags(["Operator"])

  operation(:show,
    operation_id: "reconcileLedger",
    summary: "Reconcile the ledger",
    description:
      "Checks that every transaction's entries sum to zero per currency and that every " <>
        "member account's balance equals the sum of its entries, and returns each " <>
        "discrepancy. It changes nothing. Operators only.",
    security: OpenApiSchema.security(),
    responses:
      [{200, OpenApiSchema.response("The reconciliation", OpenApi.ReconciliationDocument)}] ++
        OpenApiSchema.errors([400, 401, 403, 406])
  )

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, _params) do
    with :ok <- Query.none(conn.query_params),
         {:ok, discrepancies} <- Ledger.reconcile() do
      Response.send_document(conn, 200, JSON.show(discrepancies))
    else
      {:error, reason} -> Response.send_common_error(conn, reason)
    end
  end
end
