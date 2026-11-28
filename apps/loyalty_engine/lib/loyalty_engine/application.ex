defmodule LoyaltyEngine.Application do
  @moduledoc false

  use Application

  @impl true
  @spec start(Application.start_type(), term()) :: Supervisor.on_start()
  def start(_type, _args) do
    children = [
      LoyaltyEngine.Infrastructure.Repo,
      {Phoenix.PubSub, name: LoyaltyEngine.PubSub}
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: LoyaltyEngine.Supervisor)
  end
end
