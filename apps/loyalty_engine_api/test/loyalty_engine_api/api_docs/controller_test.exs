defmodule LoyaltyEngineApi.ApiDocs.ControllerTest do
  use LoyaltyEngineApi.ConnCase, async: true

  @moduletag :http

  test "[RM_6_25] GET /api/openapi serves the OpenAPI document of every route", %{conn: conn} do
    document = conn |> get(~p"/api/openapi") |> json_response(200)

    assert document["info"]["title"] == "Loyalty Engine API"

    documented =
      for {path, operations} <- document["paths"], verb <- Map.keys(operations), do: {verb, path}

    routes =
      for %{verb: verb, path: path} <- LoyaltyEngineApi.Router.__routes__(),
          path not in ["/api/openapi", "/api/docs"],
          do: {Atom.to_string(verb), String.replace(path, ~r/:(\w+)/, "{\\1}")}

    assert Enum.sort(documented) == Enum.sort(routes)
  end

  test "[RM_6_27] GET /api/docs serves Scalar with the OpenAPI document as a named source",
       %{conn: conn} do
    page = conn |> get(~p"/api/docs") |> html_response(200)

    assert page =~ "@scalar/api-reference"
    assert page =~ ~s(sources: [{url: "/api/openapi", slug: "loyalty-engine-api"}])
  end
end
