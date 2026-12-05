defmodule LoyaltyEngineApi.Wallets.Controller do
  @moduledoc """
  Wallet endpoints, read through the `LoyaltyEngine.Ledger` facade (D17, D18).
  `index` lists the wallets of a member the partner enrolled, checked with
  `LoyaltyEngine.Members.fetch_member/2`, and answers `404` otherwise (D46).
  Enrolling a new member always opens a wallet, so `index` also answers `404`
  when the member has none (D16).
  """

  use LoyaltyEngineApi, :controller
  use OpenApiSpex.ControllerSpecs

  alias LoyaltyEngine.Ledger
  alias LoyaltyEngine.Members
  alias LoyaltyEngineApi.JsonApi.OpenApiSchema
  alias LoyaltyEngineApi.JsonApi.Query
  alias LoyaltyEngineApi.JsonApi.Response
  alias LoyaltyEngineApi.Wallets.JSON
  alias LoyaltyEngineApi.Wallets.OpenApi

  tags(["Wallets"])

  operation(:show,
    operation_id: "fetchWallet",
    summary: "Fetch a wallet",
    parameters: [
      OpenApiSchema.partner_parameter(),
      OpenApiSchema.id_parameter(:id, "Public id of the wallet")
    ],
    security: OpenApiSchema.security(),
    responses:
      [{200, OpenApiSchema.response("The wallet and its accounts", OpenApi.WalletDocument)}] ++
        OpenApiSchema.errors([400, 401, 403, 404, 406])
  )

  operation(:index,
    operation_id: "listWallets",
    summary: "List a member's wallets",
    parameters: [
      OpenApiSchema.partner_parameter(),
      OpenApiSchema.id_parameter(:member_id, "Public id of the member")
      | OpenApiSchema.page_parameters()
    ],
    security: OpenApiSchema.security(),
    responses:
      [{200, OpenApiSchema.response("A page of the member's wallets", OpenApi.WalletCollection)}] ++
        OpenApiSchema.errors([400, 401, 403, 404, 406])
  )

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, %{"id" => id}) do
    with :ok <- Query.none(conn.query_params),
         {:ok, wallet} <- Ledger.fetch_wallet(conn.assigns.partner_id, id) do
      Response.send_document(conn, 200, JSON.show(wallet))
    else
      {:error, reason} -> Response.send_common_error(conn, reason)
    end
  end

  @spec index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def index(conn, %{"member_id" => member_id}) do
    with {:ok, page} <- Query.page(conn.query_params),
         {:ok, _enrolment} <- Members.fetch_member(conn.assigns.partner_id, member_id),
         {:ok, %{total: total} = listing} when total > 0 <-
           Ledger.list_wallets(conn.assigns.partner_id, member_id, page) do
      Response.send_document(conn, 200, JSON.index(listing))
    else
      {:ok, %{total: 0}} -> Response.send_common_error(conn, :not_found)
      {:error, reason} -> Response.send_common_error(conn, reason)
    end
  end
end
