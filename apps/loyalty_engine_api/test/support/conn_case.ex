defmodule LoyaltyEngineApi.ConnCase do
  @moduledoc """
  Test case for tests that make HTTP requests to the endpoint. Each test gets a
  `conn` and verified routes, and always starts a SQL sandbox owner through
  `LoyaltyEngine.DataCase`, so it needs the test database. Tests that do not
  need a connection or the database should use `ExUnit.Case`.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      @endpoint LoyaltyEngineApi.Endpoint

      use LoyaltyEngineApi, :verified_routes

      import Plug.Conn
      import Phoenix.ConnTest
      import LoyaltyEngineApi.ConnCase
    end
  end

  setup tags do
    LoyaltyEngine.DataCase.setup_sandbox(tags)
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end
end
