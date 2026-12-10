defmodule LoyaltyEngine.Imports.UseCases.SettleRows do
  @moduledoc """
  Use case that stores the outcomes of rows and notifies each import they
  complete, in one database transaction (D68): an import that ends is always
  notified, and a notification that fails leaves its rows pending.
  """

  alias LoyaltyEngine.Imports.Outcome
  alias LoyaltyEngine.Imports.Ports.CompletionNotifier
  alias LoyaltyEngine.Imports.Ports.RowQueue
  alias LoyaltyEngine.Imports.Row
  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Transaction

  @doc "Settles the rows with their outcomes."
  @spec call([{Row.t(), Outcome.t()}]) :: :ok
  def call(outcomes) do
    {:ok, _completed} =
      Transaction.run(fn ->
        {:ok, completed} = row_queue().settle(outcomes)
        Enum.each(completed, &(:ok = completion_notifier().notify(&1)))
        {:ok, completed}
      end)

    :ok
  end

  @spec row_queue() :: RowQueue.t()
  defp row_queue, do: Config.fetch!(LoyaltyEngine.Imports, :row_queue)

  @spec completion_notifier() :: CompletionNotifier.t()
  defp completion_notifier, do: Config.fetch!(LoyaltyEngine.Imports, :completion_notifier)
end
