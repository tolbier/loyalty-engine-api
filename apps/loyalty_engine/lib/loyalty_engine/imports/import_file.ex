defmodule LoyaltyEngine.Imports.ImportFile do
  @moduledoc """
  Reads a JSON Lines file of a partner's customers and operations (D68): one
  JSON object per line, the customers before the operations. Blank lines are
  skipped, but count in the line numbers. A file is read whole or rejected.
  """

  alias LoyaltyEngine.Imports.ImportRecord

  @typedoc "A line of the file: its number, from 1, and its record."
  @type row :: %{
          line: pos_integer(),
          record: ImportRecord.kind(),
          customer_reference: String.t(),
          data: ImportRecord.data()
        }

  @typedoc "Why a line is invalid."
  @type line_error :: ImportRecord.error() | :customer_after_operation

  @typedoc "Why a file is rejected; an invalid line, with its number."
  @type error ::
          :file_too_large
          | :too_many_lines
          | :empty_file
          | {:invalid_line, pos_integer(), line_error()}

  @max_bytes 10_000_000
  @max_lines 50_000
  @byte_order_mark "﻿"

  @doc "The size of the largest file, in bytes."
  @spec max_bytes() :: pos_integer()
  def max_bytes, do: @max_bytes

  @doc "The number of lines of the longest file, without the blank ones."
  @spec max_lines() :: pos_integer()
  def max_lines, do: @max_lines

  @doc "The rows of the file, in order, or why it is rejected."
  @spec parse(binary()) :: {:ok, [row()]} | {:error, error()}
  def parse(content) when byte_size(content) > @max_bytes, do: {:error, :file_too_large}

  def parse(content) do
    case numbered_lines(content) do
      [] -> {:error, :empty_file}
      lines when length(lines) > @max_lines -> {:error, :too_many_lines}
      lines -> rows(lines)
    end
  end

  defp numbered_lines(content) do
    content
    |> String.replace_prefix(@byte_order_mark, "")
    |> String.split("\n")
    |> Enum.with_index(1)
    |> Enum.reject(fn {line, _number} -> line =~ ~r/\A\s*\z/ end)
  end

  defp rows(lines) do
    lines
    |> Enum.reduce_while({:ok, []}, fn {line, number}, {:ok, rows} ->
      case next_record(line, rows) do
        {:ok, record} -> {:cont, {:ok, [Map.put(record, :line, number) | rows]}}
        {:error, reason} -> {:halt, {:error, {:invalid_line, number, reason}}}
      end
    end)
    |> case do
      {:ok, rows} -> {:ok, Enum.reverse(rows)}
      error -> error
    end
  end

  # The record of a line, after the rows read before it, last first.
  defp next_record(line, rows) do
    case {ImportRecord.parse(line), rows} do
      {{:ok, %{record: :customer}}, [%{record: :operation} | _rows]} ->
        {:error, :customer_after_operation}

      {result, _rows} ->
        result
    end
  end
end
