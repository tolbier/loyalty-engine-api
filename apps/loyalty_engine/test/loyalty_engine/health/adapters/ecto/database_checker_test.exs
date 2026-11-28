defmodule LoyaltyEngine.Health.Adapters.Ecto.DatabaseCheckerTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  alias LoyaltyEngine.Health.Adapters.Ecto.DatabaseChecker

  test "[RM_3_1] reports a reachable PostgreSQL database within the time limit" do
    assert DatabaseChecker.check(2_000) == :ok
  end
end
