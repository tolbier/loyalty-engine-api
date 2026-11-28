defmodule LoyaltyEngineApi.ErrorJSONTest do
  use ExUnit.Case, async: true

  test "[RM_2_5] renders 404 without a database connection" do
    assert LoyaltyEngineApi.ErrorJSON.render("404.json", %{}) == %{errors: %{detail: "Not Found"}}
  end

  test "[RM_2_5] renders 500 without a database connection" do
    assert LoyaltyEngineApi.ErrorJSON.render("500.json", %{}) ==
             %{errors: %{detail: "Internal Server Error"}}
  end
end
