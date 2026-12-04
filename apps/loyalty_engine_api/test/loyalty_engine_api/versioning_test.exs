defmodule LoyaltyEngineApi.VersioningTest do
  use LoyaltyEngineApi.ConnCase, async: true

  @moduletag :http

  import LoyaltyEngine.PortDoubles, only: [stub_with_adapter: 1]

  alias LoyaltyEngine.Ledger.Adapters.Ecto.WalletStore
  alias LoyaltyEngine.Members.Adapters.Ecto.MemberStore

  setup do
    stub_with_adapter(MemberStore)
    stub_with_adapter(WalletStore)

    :ok
  end

  test "[RM_7_3] GET /api/v1/members serves the members, with links under /api/v1", %{conn: conn} do
    body = conn |> get("/api/v1/members") |> json_api_response(200)

    assert body["links"]["first"] =~ ~r{^/api/v1/members\?}
  end

  test "[RM_7_3] GET /api/members keeps answering during the transition, with links under /api/v1",
       %{conn: conn} do
    legacy = conn |> get("/api/members") |> json_api_response(200)
    versioned = build_conn() |> get("/api/v1/members") |> json_api_response(200)

    assert legacy == versioned
  end

  test "[RM_7_3] every /api/v1 route is also served without a version until step 7.4" do
    routes = LoyaltyEngineApi.Router.__routes__()
    target = &{&1.verb, &1.plug, &1.plug_opts}

    versioned =
      for %{path: "/api/v1/" <> rest} = route <- routes, do: {"/api/" <> rest, target.(route)}

    legacy = for route <- routes, do: {route.path, target.(route)}

    assert versioned != []
    assert versioned -- legacy == []
  end

  test "[RM_7_3] the health check stays unversioned at /api/health", %{conn: conn} do
    assert conn |> get("/api/v1/health") |> response(404)
  end

  test "[RM_7_3] the OpenAPI document describes /api/v1 and the health check, not the legacy routes",
       %{conn: conn} do
    paths = conn |> get("/api/openapi") |> json_response(200) |> Map.fetch!("paths") |> Map.keys()

    assert "/api/v1/members" in paths
    assert "/api/health" in paths
    assert Enum.all?(paths, &(&1 == "/api/health" or String.starts_with?(&1, "/api/v1/")))
  end

  defp json_api_response(conn, status) do
    assert conn.status == status
    assert get_resp_header(conn, "content-type") == ["application/vnd.api+json"]
    Jason.decode!(conn.resp_body)
  end
end
