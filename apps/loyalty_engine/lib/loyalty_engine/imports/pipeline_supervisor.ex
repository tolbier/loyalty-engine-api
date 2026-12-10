defmodule LoyaltyEngine.Imports.PipelineSupervisor do
  @moduledoc """
  Supervises `Imports.Pipeline` and its watchdog: when any process of the
  pipeline dies, all of it stops and starts again, and reads the rows still
  pending in their order (D68).
  """

  use Supervisor

  alias LoyaltyEngine.Imports.Pipeline
  alias LoyaltyEngine.Imports.Pipeline.Watchdog

  @doc "Starts the pipeline, with its options, and its watchdog."
  @spec start_link([Pipeline.option()]) :: Supervisor.on_start()
  def start_link(opts), do: Supervisor.start_link(__MODULE__, opts, name: __MODULE__)

  @impl true
  @spec init([Pipeline.option()]) ::
          {:ok, {Supervisor.sup_flags(), [Supervisor.child_spec()]}}
  def init(opts) do
    Supervisor.init([{Pipeline, opts}, {Watchdog, Pipeline}], strategy: :one_for_all)
  end
end
