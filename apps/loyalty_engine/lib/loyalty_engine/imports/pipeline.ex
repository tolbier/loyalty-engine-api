defmodule LoyaltyEngine.Imports.Pipeline do
  @moduledoc """
  Broadway pipeline that applies the rows of every import (D68). `Producer`
  reads the pending rows as the processors demand them, four processors apply
  them, and a batcher stores their outcomes.

  Rows are partitioned by partner and customer, so one processor applies a
  customer's rows in their order. The rows whose outcome is not stored stay
  pending, and the producer reads them again: to apply again a row that was
  applied changes nothing, but one that failed could be applied after a later
  row of its customer, such as a redemption after an earn. So the outcome of
  a failed row is stored at once, before the next row.
  """

  use Broadway

  alias Broadway.Message
  alias LoyaltyEngine.Imports.Pipeline.Producer
  alias LoyaltyEngine.Imports.Row
  alias LoyaltyEngine.Imports.UseCases.ApplyRow
  alias LoyaltyEngine.Imports.UseCases.SettleRows

  @typedoc """
  In milliseconds: how long the producer waits to look for rows again when
  none are left, and how long a batch of outcomes waits to fill.
  """
  @type option :: {:poll_interval, pos_integer()} | {:batch_timeout, pos_integer()}

  # Well below the pool's 10 connections, which the requests need too.
  @processors 4

  @doc "Starts the pipeline, one per node."
  @spec start_link([option()]) :: Broadway.on_start()
  def start_link(opts \\ []) do
    Broadway.start_link(__MODULE__,
      name: __MODULE__,
      # When a processor dies, the whole pipeline stops, for its supervisor to
      # start it: new processors alone would go on with later rows of the
      # customers whose rows were lost.
      max_restarts: 0,
      # Long, so that when the producer dies the pipeline stops before a new
      # one sends again the rows that the processors have.
      resubscribe_interval: 10_000,
      producer: [
        module: {Producer, poll_interval: Keyword.get(opts, :poll_interval, 1_000)},
        concurrency: 1
      ],
      processors: [default: [concurrency: @processors, partition_by: &partition/1]],
      batchers: [
        default: [batch_size: 100, batch_timeout: Keyword.get(opts, :batch_timeout, 500)]
      ]
    )
  end

  defp partition(%Message{data: %Row{} = row}),
    do: :erlang.phash2({row.import.partner_id, row.customer_reference})

  @impl true
  @spec handle_message(atom(), Message.t(), term()) :: Message.t()
  def handle_message(:default, %Message{data: row} = message, _context) do
    outcome = ApplyRow.call(row)
    settle_failure(row, outcome)
    Message.put_data(message, {row, outcome})
  end

  # Raising here would let Broadway go on with the customer's next row. The
  # batcher settles it again, which changes nothing.
  defp settle_failure(row, {:failed, _reason} = outcome), do: SettleRows.insist([{row, outcome}])
  defp settle_failure(_row, _applied), do: :ok

  @impl true
  @spec handle_batch(atom(), [Message.t()], Broadway.BatchInfo.t(), term()) :: [Message.t()]
  def handle_batch(:default, messages, _batch_info, _context) do
    :ok = messages |> Enum.map(& &1.data) |> SettleRows.call()
    messages
  end
end
