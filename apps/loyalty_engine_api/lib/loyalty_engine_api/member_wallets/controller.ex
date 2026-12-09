defmodule LoyaltyEngineApi.MemberWallets.Controller do
  @moduledoc """
  A signed-in member's own balances and movements in every partner's program
  (D67), read only. Every action runs after `LoyaltyEngineApi.Auth` and
  `LoyaltyEngineApi.RequireMember`. It reads the wallets and transactions of
  the user's members from `Ledger` and the partners' names from `Partners`.
  """

  use LoyaltyEngineApi, :controller
  use OpenApiSpex.ControllerSpecs

  alias LoyaltyEngine.Identity
  alias LoyaltyEngine.Ledger
  alias LoyaltyEngine.Partners
  alias LoyaltyEngineApi.JsonApi.OpenApiSchema
  alias LoyaltyEngineApi.JsonApi.Query
  alias LoyaltyEngineApi.JsonApi.Response
  alias LoyaltyEngineApi.MemberWallets.JSON
  alias LoyaltyEngineApi.MemberWallets.OpenApi

  tags(["Members' own wallets"])

  operation(:accounts,
    operation_id: "listOwnAccounts",
    summary: "List the member's own balances",
    description: """
    The signed-in member's balance in every program they have points in, with
    the partner and program names and the currency, oldest account first.
    """,
    security: OpenApiSchema.security(),
    responses:
      [{200, OpenApiSchema.response("The member's balances", OpenApi.AccountCollection)}] ++
        OpenApiSchema.errors([400, 401, 403, 406])
  )

  operation(:movements,
    operation_id: "listOwnMovements",
    summary: "List the member's own movements",
    description: """
    The signed-in member's movements in every program, newest first, each with
    the points it moved for the member, signed, and the partner and program.
    """,
    parameters: OpenApiSchema.page_parameters(),
    security: OpenApiSchema.security(),
    responses:
      [{200, OpenApiSchema.response("A page of movements", OpenApi.MovementCollection)}] ++
        OpenApiSchema.errors([400, 401, 403, 406])
  )

  @spec accounts(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def accounts(conn, _params) do
    case Query.none(conn.query_params) do
      :ok ->
        accounts =
          conn
          |> member_ids()
          |> Ledger.list_wallets_in_every_program()
          |> Map.values()
          |> List.flatten()
          |> Enum.sort_by(& &1.id)
          |> Enum.flat_map(& &1.accounts)

        Response.send_document(conn, 200, JSON.accounts(accounts, partner_names(accounts)))

      {:error, reason} ->
        Response.send_common_error(conn, reason)
    end
  end

  @spec movements(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def movements(conn, _params) do
    member_ids = member_ids(conn)

    with {:ok, page} <- Query.page(conn.query_params),
         {:ok, listing} <- Ledger.list_member_transactions(member_ids, page) do
      accounts = for t <- listing.entries, %{account: account} <- t.entries, do: account
      names = partner_names(accounts)
      Response.send_document(conn, 200, JSON.movements(listing, member_ids, names))
    else
      {:error, reason} -> Response.send_common_error(conn, reason)
    end
  end

  defp member_ids(conn), do: Identity.member_ids(conn.assigns.current_user)

  defp partner_names(accounts) do
    accounts
    |> Enum.map(& &1.program.partner_id)
    |> Enum.uniq()
    |> Partners.list_partners_by_ids()
    |> Map.new(fn {id, partner} -> {id, partner.name} end)
  end
end
