defmodule LoyaltyEngine.Imports.Ports.RowQueue do
  @moduledoc """
  Outbound port of `Imports.Pipeline` and `SettleRows` (D68): the rows of
  every import as a queue, whose pending ones are taken in order and then
  settled.
  """

  alias LoyaltyEngine.Imports.Import
  alias LoyaltyEngine.Imports.Outcome
  alias LoyaltyEngine.Imports.Row

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Returns the pending rows that can be applied, each with its import, oldest
  first, up to a limit and leaving out those with the given ids, or
  `{:error, :unavailable}` when they cannot be read now. An operation cannot
  while a customer of its import is pending.
  """
  @callback list_pending(limit :: pos_integer(), except :: [pos_integer()]) ::
              {:ok, [Row.t()]} | {:error, :unavailable}

  @doc """
  Stores the outcomes of rows, together, adds them to the progress of their
  imports, and completes those left without pending rows, which it returns. A
  row already settled keeps its own outcome and is not counted again.
  """
  @callback settle([{Row.t(), Outcome.t()}]) :: {:ok, [Import.t()]}
end
