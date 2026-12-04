defmodule LoyaltyEngineApi.ConnCase do
  @moduledoc """
  Test case for tests that make HTTP requests to the endpoint. Each test gets a
  `conn` and verified routes, and always starts a SQL sandbox owner through
  `LoyaltyEngine.DataCase`, so it needs the test database. Tests that do not
  need a connection or the database should use `ExUnit.Case`.
  """

  use ExUnit.CaseTemplate

  alias OpenApiSpex.Plug.PutApiSpec
  alias OpenApiSpex.TestAssertions

  using do
    quote do
      @endpoint LoyaltyEngineApi.Endpoint

      use LoyaltyEngineApi, :verified_routes

      import Plug.Conn
      import Phoenix.ConnTest
      import LoyaltyEngineApi.ConnCase
    end
  end

  @doc """
  Asserts that a response matches the schema that the OpenAPI document of its
  controller action declares for its status (D40). Responses sent before a
  controller runs, such as a `415` of the endpoint, have no operation.
  """
  def assert_documented(%Plug.Conn{private: %{phoenix_controller: controller}} = conn) do
    if function_exported?(controller, :open_api_operation, 1) do
      %{operationId: operation_id} = controller.open_api_operation(conn.private.phoenix_action)

      conn
      |> PutApiSpec.call(LoyaltyEngineApi.ApiSpec)
      |> TestAssertions.assert_operation_response(operation_id)
    end

    conn
  end

  def assert_documented(conn), do: conn

  setup tags do
    LoyaltyEngine.DataCase.setup_sandbox(tags)
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end
end
