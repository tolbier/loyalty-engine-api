defmodule LoyaltyEngineApi.JsonApi.ErrorJSONTest do
  use ExUnit.Case, async: true

  @moduletag :unit

  test "[RM_3_1] renders 404 without a database connection" do
    assert LoyaltyEngineApi.JsonApi.ErrorJSON.render("404.json", %{}) == %{
             errors: %{detail: "Not Found"}
           }
  end

  test "[RM_3_1] renders 500 without a database connection" do
    assert LoyaltyEngineApi.JsonApi.ErrorJSON.render("500.json", %{}) ==
             %{errors: %{detail: "Internal Server Error"}}
  end
end
