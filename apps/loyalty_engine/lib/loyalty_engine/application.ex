defmodule LoyaltyEngine.Application do
  @moduledoc false

  use Application

  @impl true
  @spec start(Application.start_type(), term()) :: Supervisor.on_start()
  def start(_type, _args) do
    children = [
      LoyaltyEngine.Infrastructure.Repo,
      {Phoenix.PubSub, name: LoyaltyEngine.PubSub},
      # After the Repo, which the webhook deliveries read (D62).
      {Oban, Application.fetch_env!(:loyalty_engine, Oban)}
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: LoyaltyEngine.Supervisor)
  end
end
