defmodule LoyaltyEngineApi.JsonApi.ErrorRenderingTest do
  use LoyaltyEngineApi.ConnCase, async: true

  @moduletag :http

  for accept <- ["application/json", "application/vnd.api+json"] do
    test "[RM_3_1] renders 404 for an unknown route requested as #{accept}", %{conn: conn} do
      conn = conn |> put_req_header("accept", unquote(accept)) |> get("/api/unknown")

      assert conn.status == 404
      assert Jason.decode!(conn.resp_body) == %{"errors" => %{"detail" => "Not Found"}}
    end
  end
end
