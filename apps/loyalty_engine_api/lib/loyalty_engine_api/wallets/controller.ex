defmodule LoyaltyEngineApi.Wallets.Controller do
  @moduledoc """
  Wallet endpoints, read only through the `LoyaltyEngine.Loyalty` facade (D17,
  D18). Registering a member always opens a wallet, so a member without wallets
  does not exist, and `index` answers `404` when the member has none (D16).
  """

  use LoyaltyEngineApi, :controller

  alias LoyaltyEngine.Loyalty
  alias LoyaltyEngineApi.JsonApi.Query
  alias LoyaltyEngineApi.JsonApi.Response
  alias LoyaltyEngineApi.Wallets.JSON

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, %{"id" => id}) do
    with :ok <- Query.none(conn.query_params),
         {:ok, wallet} <- Loyalty.fetch_wallet(id) do
      Response.send_document(conn, 200, JSON.show(wallet))
    else
      {:error, reason} -> Response.send_common_error(conn, reason)
    end
  end

  @spec index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def index(conn, %{"member_id" => member_id}) do
    with {:ok, page} <- Query.page(conn.query_params),
         {:ok, %{total: total} = listing} when total > 0 <- Loyalty.list_wallets(member_id, page) do
      Response.send_document(conn, 200, JSON.index(listing))
    else
      {:ok, %{total: 0}} -> Response.send_common_error(conn, :not_found)
      {:error, reason} -> Response.send_common_error(conn, reason)
    end
  end
end
