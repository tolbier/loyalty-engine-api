defmodule LoyaltyEngineApi.Application do
  @moduledoc false

  use Application

  @impl true
  @spec start(Application.start_type(), term()) :: Supervisor.on_start()
  def start(_type, _args) do
    children = [
      {LoyaltyEngineApi.RateLimit, clean_period: :timer.minutes(10)},
      LoyaltyEngineApi.DemoReceiver.Inbox,
      LoyaltyEngineApi.Endpoint
    ]

    opts = [strategy: :one_for_one, name: LoyaltyEngineApi.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Updates the endpoint configuration when the application is upgraded.
  @impl true
  @spec config_change(keyword(), keyword(), [atom()]) :: :ok
  def config_change(changed, _new, removed) do
    LoyaltyEngineApi.Endpoint.config_change(changed, removed)
    :ok
  end
end
