defmodule LoyaltyEngineApi.Wallets.ControllerTest do
  use LoyaltyEngineApi.ConnCase, async: true

  @moduletag :http

  import Mox

  alias LoyaltyEngine.Accounts.Adapters.Ecto.MemberStore
  alias LoyaltyEngine.Accounts.MemberFetcherMock
  alias LoyaltyEngine.Accounts.MemberRegistrarMock
  alias LoyaltyEngine.Loyalty.Adapters.Ecto.WalletStore
  alias LoyaltyEngine.Loyalty.WalletFetcherMock
  alias LoyaltyEngine.Loyalty.WalletListerMock
  alias LoyaltyEngine.Loyalty.WalletOpenerMock

  @media_type "application/vnd.api+json"

  setup :verify_on_exit!

  setup do
    for mock <- [MemberRegistrarMock, MemberFetcherMock], do: stub_with(mock, MemberStore)

    for mock <- [WalletOpenerMock, WalletFetcherMock, WalletListerMock],
        do: stub_with(mock, WalletStore)

    {:ok, %{member: member, wallet: wallet}} =
      LoyaltyEngine.Accounts.register(%{name: "Ada", email: "ada@example.com"})

    %{member_id: member.public_id, wallet_id: wallet.public_id}
  end

  describe "GET /api/wallets/:id" do
    test "[RM_5_6] GET /api/wallets/:id returns the wallet and the public id of its member",
         %{conn: conn, member_id: member_id, wallet_id: wallet_id} do
      conn = get(conn, ~p"/api/wallets/#{wallet_id}")

      assert json_response(conn, 200, @media_type) == %{
               "data" => %{
                 "type" => "wallets",
                 "id" => wallet_id,
                 "attributes" => %{"balance" => 0},
                 "relationships" => %{
                   "member" => %{"data" => %{"type" => "members", "id" => member_id}}
                 },
                 "links" => %{"self" => "/api/wallets/#{wallet_id}"}
               }
             }
    end

    for id <- [Ecto.UUID.generate(), "42"] do
      test "[RM_5_6] GET /api/wallets/#{id} returns 404 for an unknown wallet", %{conn: conn} do
        conn = get(conn, "/api/wallets/" <> unquote(id))

        assert %{"errors" => [%{"status" => "404", "code" => "not_found"}]} =
                 json_response(conn, 404, @media_type)
      end
    end

    test "[RM_5_6] GET /api/wallets/:id returns 400 for a query parameter",
         %{conn: conn, wallet_id: wallet_id} do
      conn = get(conn, "/api/wallets/#{wallet_id}?include=member")

      assert %{"errors" => [%{"status" => "400", "code" => "bad_request"}]} =
               json_response(conn, 400, @media_type)
    end
  end

  describe "GET /api/members/:id/wallets" do
    test "[RM_5_6] GET /api/members/:id/wallets lists the member's wallets with pagination",
         %{conn: conn, member_id: member_id, wallet_id: wallet_id} do
      conn = get(conn, ~p"/api/members/#{member_id}/wallets")

      path = "/api/members/#{member_id}/wallets"

      assert json_response(conn, 200, @media_type) == %{
               "data" => [
                 %{
                   "type" => "wallets",
                   "id" => wallet_id,
                   "attributes" => %{"balance" => 0},
                   "relationships" => %{
                     "member" => %{"data" => %{"type" => "members", "id" => member_id}}
                   },
                   "links" => %{"self" => "/api/wallets/#{wallet_id}"}
                 }
               ],
               "links" => %{
                 "first" => "#{path}?page[number]=1&page[size]=20",
                 "prev" => nil,
                 "next" => nil,
                 "last" => "#{path}?page[number]=1&page[size]=20"
               },
               "meta" => %{"total" => 1}
             }
    end

    test "[RM_5_6] GET /api/members/:id/wallets returns an empty page after the last",
         %{conn: conn, member_id: member_id} do
      conn = get(conn, "/api/members/#{member_id}/wallets?page[number]=2&page[size]=1")

      assert %{"data" => [], "meta" => %{"total" => 1}, "links" => links} =
               json_response(conn, 200, @media_type)

      assert links["prev"] == "/api/members/#{member_id}/wallets?page[number]=1&page[size]=1"
    end

    test "[RM_5_6] GET /api/members/:id/wallets links with the member's id as stored",
         %{conn: conn, member_id: member_id} do
      conn = get(conn, "/api/members/#{String.upcase(member_id)}/wallets")

      assert json_response(conn, 200, @media_type)["links"]["first"] ==
               "/api/members/#{member_id}/wallets?page[number]=1&page[size]=20"
    end

    for id <- [Ecto.UUID.generate(), "42"] do
      test "[RM_5_6] GET /api/members/#{id}/wallets returns 404 for an unknown member",
           %{conn: conn} do
        conn = get(conn, "/api/members/" <> unquote(id) <> "/wallets")

        assert %{"errors" => [%{"status" => "404", "code" => "not_found"}]} =
                 json_response(conn, 404, @media_type)
      end
    end

    for query <- ["page[size]=0", "page[number]=x", "sort=balance"] do
      test "[RM_5_6] GET /api/members/:id/wallets returns 400 for #{query}",
           %{conn: conn, member_id: member_id} do
        conn = get(conn, "/api/members/#{member_id}/wallets?" <> unquote(query))

        assert %{"errors" => [%{"status" => "400", "code" => "bad_request"}]} =
                 json_response(conn, 400, @media_type)
      end
    end
  end

  test "[RM_5_7] GET /api/members/:id/wallets returns 400 for a page whose offset does not fit in a bigint",
       %{conn: conn, member_id: member_id} do
    conn = get(conn, "/api/members/#{member_id}/wallets?page[number]=9223372036854775807")

    assert %{"errors" => [%{"status" => "400"}]} = json_response(conn, 400, @media_type)
  end

  defp json_response(conn, status, media_type) do
    assert conn.status == status
    assert get_resp_header(conn, "content-type") == [media_type]
    Jason.decode!(conn.resp_body)
  end
end
