defmodule LoyaltyEngineApi.Members.ControllerTest do
  use LoyaltyEngineApi.ConnCase, async: true

  @moduletag :http

  import Mox

  alias LoyaltyEngine.Accounts.Adapters.Ecto.MemberStore
  alias LoyaltyEngine.Accounts.MemberFetcherMock
  alias LoyaltyEngine.Accounts.MemberListerMock
  alias LoyaltyEngine.Accounts.MemberRegistrarMock
  alias LoyaltyEngine.Loyalty.Adapters.Ecto.WalletStore
  alias LoyaltyEngine.Loyalty.WalletFetcherMock
  alias LoyaltyEngine.Loyalty.WalletOpenerMock

  @media_type "application/vnd.api+json"

  setup :verify_on_exit!

  setup do
    for mock <- [MemberRegistrarMock, MemberListerMock, MemberFetcherMock],
        do: stub_with(mock, MemberStore)

    for mock <- [WalletOpenerMock, WalletFetcherMock], do: stub_with(mock, WalletStore)
    :ok
  end

  describe "POST /api/members" do
    test "[RM_5_4] POST /api/members creates a member with its wallet", %{conn: conn} do
      conn = post_member(conn, %{"name" => "Ada Lovelace", "email" => "ada@example.com"})

      assert %{"data" => data} = json_response(conn, 201, @media_type)
      assert %{"type" => "members", "id" => id} = data
      assert data["attributes"] == %{"name" => "Ada Lovelace", "email" => "ada@example.com"}
      assert data["links"] == %{"self" => "/api/members/#{id}"}

      assert data["relationships"] == %{
               "wallet" => %{"links" => %{"related" => "/api/members/#{id}/wallet"}}
             }

      assert get_resp_header(conn, "location") == ["/api/members/#{id}"]
      assert {:ok, _uuid} = Ecto.UUID.cast(id)

      wallet_conn = get(build_conn(), ~p"/api/members/#{id}/wallet")
      assert %{"data" => %{"type" => "wallets"}} = json_response(wallet_conn, 200, @media_type)
    end

    test "[RM_5_4] POST /api/members returns one 422 error per invalid attribute",
         %{conn: conn} do
      conn = post_member(conn, %{"name" => "", "email" => "ada"})

      assert %{"errors" => errors} = json_response(conn, 422, @media_type)

      assert errors |> Enum.map(&{&1["code"], &1["source"]["pointer"]}) |> Enum.sort() == [
               {"invalid_format", "/data/attributes/email"},
               {"required", "/data/attributes/name"}
             ]

      assert Enum.all?(errors, &(&1["status"] == "422" and is_binary(&1["title"])))
    end

    test "[RM_5_4] POST /api/members treats missing attributes as required", %{conn: conn} do
      conn = post_document(conn, %{"data" => %{"type" => "members"}})

      assert %{"errors" => errors} = json_response(conn, 422, @media_type)
      assert errors |> Enum.map(& &1["code"]) |> Enum.uniq() == ["required"]
    end

    test "[RM_5_4] POST /api/members returns 422 taken for an email already used",
         %{conn: conn} do
      post_member(conn, %{"name" => "Ada", "email" => "ada@example.com"})

      conn = post_member(build_conn(), %{"name" => "Other", "email" => "ADA@example.com"})

      assert %{"errors" => [error]} = json_response(conn, 422, @media_type)
      assert error["code"] == "taken"
      assert error["source"] == %{"pointer" => "/data/attributes/email"}
    end

    test "[RM_5_4] POST /api/members returns 409 for a type other than members",
         %{conn: conn} do
      conn = post_document(conn, %{"data" => %{"type" => "wallets", "attributes" => %{}}})

      assert %{"errors" => [%{"status" => "409", "code" => "conflict"}]} =
               json_response(conn, 409, @media_type)
    end

    test "[RM_5_4] POST /api/members returns 403 for a client-generated id", %{conn: conn} do
      document = %{
        "data" => %{"type" => "members", "id" => Ecto.UUID.generate(), "attributes" => %{}}
      }

      conn = post_document(conn, document)

      assert %{"errors" => [%{"status" => "403", "code" => "client_generated_id"}]} =
               json_response(conn, 403, @media_type)
    end

    for body <- [~s({"data": []}), ~s([]), ~s({"meta": {}})] do
      test "[RM_5_4] POST /api/members returns 400 for the document #{body}", %{conn: conn} do
        conn =
          conn
          |> put_req_header("content-type", @media_type)
          |> post(~p"/api/members", unquote(body))

        assert %{"errors" => [%{"status" => "400", "code" => "bad_request"}]} =
                 json_response(conn, 400, @media_type)
      end
    end

    test "[RM_5_4] POST /api/members returns 400 for malformed JSON", %{conn: conn} do
      {400, _headers, body} =
        assert_error_sent(400, fn ->
          conn
          |> put_req_header("content-type", @media_type)
          |> post(~p"/api/members", "{")
        end)

      assert %{"errors" => [%{"status" => "400", "code" => "bad_request"}]} = Jason.decode!(body)
    end

    for content_type <- ["application/json", "application/vnd.api+json; charset=utf-8"] do
      test "[RM_5_4] POST /api/members returns 415 for Content-Type #{content_type}",
           %{conn: conn} do
        conn =
          conn
          |> put_req_header("content-type", unquote(content_type))
          |> post(~p"/api/members", Jason.encode!(member_document(%{})))

        assert %{"errors" => [%{"status" => "415", "code" => "unsupported_media_type"}]} =
                 json_response(conn, 415, @media_type)
      end
    end

    test "[RM_5_4] POST /api/members returns 500 if the new member already has a wallet",
         %{conn: conn} do
      expect(WalletOpenerMock, :open, fn _member_id -> {:error, :wallet_exists} end)

      conn = post_member(conn, %{"name" => "Ada", "email" => "ada@example.com"})

      assert %{"errors" => [%{"status" => "500", "code" => "internal_server_error"}]} =
               json_response(conn, 500, @media_type)
    end
  end

  describe "GET /api/members" do
    setup %{conn: conn} do
      ids =
        for n <- 1..3 do
          conn = post_member(conn, %{"name" => "Member #{n}", "email" => "m#{n}@example.com"})
          json_response(conn, 201, @media_type)["data"]["id"]
        end

      %{ids: ids}
    end

    test "[RM_5_4] GET /api/members lists members in order with pagination links",
         %{conn: conn, ids: ids} do
      conn = get(conn, ~p"/api/members")

      assert %{"data" => data, "links" => links, "meta" => meta} =
               json_response(conn, 200, @media_type)

      assert Enum.map(data, & &1["id"]) == ids
      assert meta == %{"total" => 3}

      assert links == %{
               "first" => "/api/members?page[number]=1&page[size]=20",
               "prev" => nil,
               "next" => nil,
               "last" => "/api/members?page[number]=1&page[size]=20"
             }
    end

    test "[RM_5_4] GET /api/members returns the requested page", %{conn: conn, ids: ids} do
      conn = get(conn, "/api/members?page[number]=2&page[size]=2")

      assert %{"data" => [%{"id" => id}], "links" => links} =
               json_response(conn, 200, @media_type)

      assert id == List.last(ids)
      assert links["prev"] == "/api/members?page[number]=1&page[size]=2"
      assert links["next"] == nil
      assert links["last"] == "/api/members?page[number]=2&page[size]=2"
    end

    test "[RM_5_4] GET /api/members links to the next page", %{conn: conn} do
      conn = get(conn, "/api/members?page[number]=1&page[size]=2")

      assert json_response(conn, 200, @media_type)["links"]["next"] ==
               "/api/members?page[number]=2&page[size]=2"
    end

    for query <- [
          "page[number]=0",
          "page[size]=101",
          "page[size]=abc",
          "page[number]=1.5",
          "page[cursor]=x",
          "page=1",
          "sort=name"
        ] do
      test "[RM_5_4] GET /api/members returns 400 for #{query}", %{conn: conn} do
        conn = get(conn, "/api/members?" <> unquote(query))

        assert %{"errors" => [%{"status" => "400", "code" => "bad_request"}]} =
                 json_response(conn, 400, @media_type)
      end
    end
  end

  describe "GET /api/members/:id" do
    test "[RM_5_4] GET /api/members/:id returns the member", %{conn: conn} do
      created = conn |> post_member(%{"name" => "Ada", "email" => "ada@example.com"})
      %{"data" => %{"id" => id} = data} = json_response(created, 201, @media_type)

      conn = get(build_conn(), ~p"/api/members/#{id}")

      assert json_response(conn, 200, @media_type) == %{"data" => data}
    end

    for id <- [Ecto.UUID.generate(), "42"] do
      test "[RM_5_4] GET /api/members/#{id} returns 404 for an unknown member", %{conn: conn} do
        conn = get(conn, "/api/members/" <> unquote(id))

        assert %{"errors" => [%{"status" => "404", "code" => "not_found"}]} =
                 json_response(conn, 404, @media_type)
      end
    end

    test "[RM_5_4] GET /api/members/:id returns 400 for a query parameter", %{conn: conn} do
      conn = get(conn, "/api/members/#{Ecto.UUID.generate()}?include=wallet")

      assert json_response(conn, 400, @media_type)["errors"] |> hd() |> Map.get("code") ==
               "bad_request"
    end
  end

  describe "GET /api/members/:id/wallet" do
    test "[RM_5_4] GET /api/members/:id/wallet returns the wallet with a zero balance",
         %{conn: conn} do
      created = post_member(conn, %{"name" => "Ada", "email" => "ada@example.com"})
      member_id = json_response(created, 201, @media_type)["data"]["id"]

      conn = get(build_conn(), ~p"/api/members/#{member_id}/wallet")

      assert %{"data" => data} = json_response(conn, 200, @media_type)
      assert %{"type" => "wallets", "id" => wallet_id, "attributes" => %{"balance" => 0}} = data
      assert {:ok, _uuid} = Ecto.UUID.cast(wallet_id)
      assert data["links"] == %{"self" => "/api/members/#{member_id}/wallet"}

      assert data["relationships"] == %{
               "member" => %{
                 "data" => %{"type" => "members", "id" => member_id},
                 "links" => %{"related" => "/api/members/#{member_id}"}
               }
             }
    end

    test "[RM_5_4] GET /api/members/:id/wallet returns 404 for an unknown member",
         %{conn: conn} do
      conn = get(conn, ~p"/api/members/#{Ecto.UUID.generate()}/wallet")

      assert %{"errors" => [%{"status" => "404", "code" => "not_found"}]} =
               json_response(conn, 404, @media_type)
    end
  end

  test "[RM_5_4] responses never contain the internal member id", %{conn: conn} do
    created = post_member(conn, %{"name" => "Ada", "email" => "ada@example.com"})
    id = json_response(created, 201, @media_type)["data"]["id"]
    {:ok, member} = LoyaltyEngine.Accounts.fetch_member(id)

    for path <- ["/api/members", "/api/members/#{id}", "/api/members/#{id}/wallet"] do
      body = get(build_conn(), path).resp_body

      refute body =~ ~s("id":#{member.id})
      refute body =~ ~s("member_id")
    end
  end

  test "[RM_5_4] returns 406 for an Accept header that admits no JSON format", %{conn: conn} do
    {406, _headers, body} =
      assert_error_sent(406, fn ->
        conn |> put_req_header("accept", "text/html") |> get(~p"/api/members")
      end)

    assert %{"errors" => [%{"status" => "406", "code" => "not_acceptable"}]} = Jason.decode!(body)
  end

  defp post_member(conn, attributes), do: post_document(conn, member_document(attributes))

  defp member_document(attributes),
    do: %{"data" => %{"type" => "members", "attributes" => attributes}}

  defp post_document(conn, document) do
    conn
    |> put_req_header("content-type", @media_type)
    |> post(~p"/api/members", Jason.encode!(document))
  end

  defp json_response(conn, status, media_type) do
    assert conn.status == status
    assert get_resp_header(conn, "content-type") == [media_type]
    Jason.decode!(conn.resp_body)
  end
end
