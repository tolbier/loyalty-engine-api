defmodule LoyaltyEngine.Application do
  @moduledoc false

  use Application

  alias LoyaltyEngine.Infrastructure.Config

  @impl true
  @spec start(Application.start_type(), term()) :: Supervisor.on_start()
  def start(_type, _args) do
    children =
      [
        LoyaltyEngine.Infrastructure.Repo,
        {Phoenix.PubSub, name: LoyaltyEngine.PubSub},
        # After the Repo, which the webhook deliveries read (D62).
        {Oban, Application.fetch_env!(:loyalty_engine, Oban)}
      ] ++ import_pipeline()

    Supervisor.start_link(children, strategy: :one_for_one, name: LoyaltyEngine.Supervisor)
  end

  # After the Repo, whose import rows it reads, and Oban, which takes the
  # webhooks (D68).
  defp import_pipeline do
    if Config.fetch!(LoyaltyEngine.Imports, :start_pipeline),
      do: [LoyaltyEngine.Imports.PipelineSupervisor],
      else: []
  end
end
