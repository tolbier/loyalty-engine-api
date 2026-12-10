defmodule LoyaltyEngine.Imports.UseCases.SettleRows do
  @moduledoc """
  Use case that stores the outcomes of rows and notifies each import they
  complete, in one database transaction (D68): an import that ends is always
  notified, and a notification that fails leaves its rows pending. It waits for
  an unavailable database, so outcomes are stored in the order they come.
  """

  require Logger

  alias LoyaltyEngine.Imports.Outcome
  alias LoyaltyEngine.Imports.Ports.CompletionNotifier
  alias LoyaltyEngine.Imports.Ports.RowQueue
  alias LoyaltyEngine.Imports.Row
  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Outage
  alias LoyaltyEngine.Infrastructure.Transaction

  @pause_ms 500

  @doc "Settles the rows with their outcomes."
  @spec call([{Row.t(), Outcome.t()}]) :: :ok
  def call(outcomes) do
    {:ok, _completed} =
      Outage.wait_out(fn -> Transaction.run(fn -> settle(outcomes) end) end)

    :ok
  end

  @doc """
  Settles the rows as `call/1` does, trying again after any error, however
  long, for rows that nothing may overtake.
  """
  @spec insist([{Row.t(), Outcome.t()}]) :: :ok
  def insist(outcomes) do
    call(outcomes)
  catch
    kind, reason ->
      Logger.error(
        "could not settle import rows: " <> Exception.format_banner(kind, reason, __STACKTRACE__)
      )

      Process.sleep(@pause_ms)
      insist(outcomes)
  end

  defp settle(outcomes) do
    {:ok, completed} = row_queue().settle(outcomes)
    Enum.each(completed, &(:ok = completion_notifier().notify(&1)))
    {:ok, completed}
  end

  @spec row_queue() :: RowQueue.t()
  defp row_queue, do: Config.fetch!(LoyaltyEngine.Imports, :row_queue)

  @spec completion_notifier() :: CompletionNotifier.t()
  defp completion_notifier, do: Config.fetch!(LoyaltyEngine.Imports, :completion_notifier)
end
