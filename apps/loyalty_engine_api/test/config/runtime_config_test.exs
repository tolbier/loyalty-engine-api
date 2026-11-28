defmodule LoyaltyEngineApi.RuntimeConfigTest do
  # Not async: the tests change environment variables, which are shared by the
  # whole VM.
  use ExUnit.Case, async: false

  @moduletag :unit

  @runtime_config Path.expand("../../../../config/runtime.exs", __DIR__)

  setup do
    previous = System.get_env("PORT")
    on_exit(fn -> restore_port(previous) end)
    System.delete_env("PORT")
  end

  test "[RM_2_2] uses port 4000 when PORT is unset" do
    assert http_port() == 4000
  end

  test "[RM_2_2] reads the HTTP port from PORT" do
    System.put_env("PORT", "4321")

    assert http_port() == 4321
  end

  for value <- ["", "0", "65536", "abc", "4000abc"] do
    test "[RM_2_2] rejects #{inspect(value)} as PORT naming the variable" do
      System.put_env("PORT", unquote(value))

      assert_raise RuntimeError,
                   "environment variable PORT must be an integer between 1 and 65535",
                   &http_port/0
    end
  end

  test "[RM_2_6] leaves the test HTTP port to runtime.exs" do
    endpoint =
      "../../../../config/config.exs"
      |> Path.expand(__DIR__)
      |> Config.Reader.read!(env: :test)
      |> get_in([:loyalty_engine_api, LoyaltyEngineApi.Endpoint])

    refute Keyword.has_key?(endpoint[:http], :port)
  end

  defp http_port do
    @runtime_config
    |> Config.Reader.read!(env: :test)
    |> get_in([:loyalty_engine_api, LoyaltyEngineApi.Endpoint, :http, :port])
  end

  defp restore_port(nil), do: System.delete_env("PORT")
  defp restore_port(value), do: System.put_env("PORT", value)
end
