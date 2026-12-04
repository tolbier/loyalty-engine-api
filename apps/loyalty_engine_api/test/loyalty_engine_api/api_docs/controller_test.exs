defmodule LoyaltyEngineApi.ApiDocs.ControllerTest do
  use LoyaltyEngineApi.ConnCase, async: true

  @moduletag :http

  test "[RM_6_27] GET /api/docs mounts Scalar once, on its own element", %{conn: conn} do
    page = conn |> get(~p"/api/docs") |> html_response(200)

    assert page =~ "@scalar/api-reference"
    assert page =~ ~s[Scalar.createApiReference("#scalar", {url: "/api/openapi"})]
    refute page =~ ~s(id="api-reference")
  end

  test "[RM_7_3] GET /api/openapi serves the OpenAPI document of every documented route", %{
    conn: conn
  } do
    document = conn |> get(~p"/api/openapi") |> json_response(200)

    assert document["info"]["title"] == "Loyalty Engine API"

    documented =
      for {path, operations} <- document["paths"], verb <- Map.keys(operations), do: {verb, path}

    routes =
      for %{verb: verb, path: path} = route <- LoyaltyEngineApi.Router.__routes__(),
          LoyaltyEngineApi.ApiSpec.documented_route?(route),
          do: {Atom.to_string(verb), String.replace(path, ~r/:(\w+)/, "{\\1}")}

    assert Enum.sort(documented) == Enum.sort(routes)
  end
end
