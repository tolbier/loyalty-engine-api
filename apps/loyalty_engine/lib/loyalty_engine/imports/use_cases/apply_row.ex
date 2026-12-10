defmodule LoyaltyEngine.Imports.UseCases.ApplyRow do
  @moduledoc """
  Use case that applies a row of an import (D68), with its import loaded. An
  unexpected error is tried three times in place, so the customer's later
  rows wait, and then fails the row with `internal_error`. An unavailable
  database is no error of the row: it waits for it, however long.
  """

  require Logger

  alias LoyaltyEngine.Imports.Outcome
  alias LoyaltyEngine.Imports.Row
  alias LoyaltyEngine.Imports.UseCases.ApplyCustomer
  alias LoyaltyEngine.Imports.UseCases.ApplyOperation
  alias LoyaltyEngine.Infrastructure.Outage

  @attempts 3
  @pause_ms 100

  @doc "Applies the row and returns its outcome, without storing it."
  @spec call(Row.t()) :: Outcome.t()
  def call(%Row{} = row), do: attempt(row, 1)

  defp attempt(row, number) do
    Outage.wait_out(fn -> apply_record(row) end)
  catch
    kind, reason ->
      Logger.error(
        "attempt #{number} of import row #{row.id} failed: " <>
          Exception.format_banner(kind, reason, __STACKTRACE__)
      )

      retry(row, number)
  end

  defp retry(_row, @attempts), do: {:failed, "internal_error"}

  defp retry(row, number) do
    Process.sleep(@pause_ms * number)
    attempt(row, number + 1)
  end

  defp apply_record(%Row{record: :customer} = row), do: ApplyCustomer.call(row)
  defp apply_record(%Row{record: :operation} = row), do: ApplyOperation.call(row)
end
