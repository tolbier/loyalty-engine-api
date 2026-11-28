defmodule LoyaltyEngine.ConventionsTest do
  use ExUnit.Case, async: true

  @moduletag :unit

  test "[RM_3_1] every domain test file declares exactly one test type" do
    assert LoyaltyEngine.TestTypes.files_without_one_type(Path.expand(".", __DIR__)) == []
  end
end
