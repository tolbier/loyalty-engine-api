defmodule LoyaltyEngineApi.ConventionsTest do
  use ExUnit.Case, async: true

  @moduletag :unit

  test "[RM_3_1] every API test file declares exactly one test type" do
    assert LoyaltyEngine.TestTypes.files_without_one_type(Path.expand(".", __DIR__)) == []
  end

  test "[RM_3_1] every controller has a requests file for its capability" do
    lib_dir = Path.expand("../lib/loyalty_engine_api", __DIR__)
    requests_dir = Path.expand("../requests", __DIR__)

    missing =
      lib_dir
      |> Path.join("*/controller.ex")
      |> Path.wildcard()
      |> Enum.map(&(&1 |> Path.dirname() |> Path.basename()))
      |> Enum.reject(&File.exists?(Path.join(requests_dir, "#{&1}.http")))

    assert missing == []
  end
end
