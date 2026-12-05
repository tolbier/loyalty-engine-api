defmodule LoyaltyEngineApi.Sessions.ThrottleTest do
  # Changes the application environment, so it does not run async.
  use ExUnit.Case, async: false

  @moduletag :unit

  alias LoyaltyEngineApi.Sessions.Throttle

  setup do
    Application.put_env(:loyalty_engine_api, :client_ip_header, "fly-client-ip")
    on_exit(fn -> Application.delete_env(:loyalty_engine_api, :client_ip_header) end)
  end

  test "[RM_7_5] counts the address of the proxy's header, not the proxy's own" do
    client = "203.0.113.#{:rand.uniform(254)}-#{System.unique_integer([:positive])}"

    conn = fn peer ->
      %{Plug.Test.conn(:post, "/") | remote_ip: peer}
      |> Plug.Conn.put_req_header("fly-client-ip", client)
    end

    for n <- 1..20, do: assert(Throttle.check(conn.({10, 0, 0, n}), nil) == :ok)

    assert {:error, {:too_many_requests, seconds}} = Throttle.check(conn.({10, 0, 1, 1}), nil)
    assert seconds in 1..3600
  end
end
