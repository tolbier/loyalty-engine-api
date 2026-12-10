defmodule LoyaltyEngine.Imports.ImportFile do
  @moduledoc """
  Reads a JSON Lines file of a partner's customers and operations (D68): one
  JSON object per line, the customers before the operations. Blank lines are
  skipped, but count in the line numbers. A file is read whole or rejected, a
  line at a time, up to the first one that is not valid.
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
  @type line_error :: ImportRecord.error() | :line_too_long | :customer_after_operation

  @typedoc "Why a file is rejected; an invalid line, with its number."
  @type error ::
          :file_too_large
          | :too_many_lines
          | :empty_file
          | {:invalid_line, pos_integer(), line_error()}

  @max_bytes 10_000_000
  @max_lines 50_000
  @max_line_bytes 10_000
  @spaces ~c" \t\r\v\f"
  @byte_order_mark "\uFEFF"

  @doc "The size of the largest file, in bytes."
  @spec max_bytes() :: pos_integer()
  def max_bytes, do: @max_bytes

  @doc "The number of lines of the longest file, without the blank ones."
  @spec max_lines() :: pos_integer()
  def max_lines, do: @max_lines

  @doc "The size of the longest line, in bytes, without the spaces before its record."
  @spec max_line_bytes() :: pos_integer()
  def max_line_bytes, do: @max_line_bytes

  @doc "The rows of the file, in order, or why it is rejected."
  @spec parse(binary()) :: {:ok, [row()]} | {:error, error()}
  def parse(content) when byte_size(content) > @max_bytes, do: {:error, :file_too_large}
  def parse(content), do: content |> String.replace_prefix(@byte_order_mark, "") |> read(1, [], 0)

  # Reads the content from a line of the file on, after the rows before it,
  # last first, and their count. It skips the spaces before a record, and so
  # the blank lines, without splitting them.
  defp read("", _number, [], 0), do: {:error, :empty_file}
  defp read("", _number, rows, _count), do: {:ok, Enum.reverse(rows)}

  defp read(<<?\n, rest::binary>>, number, rows, count),
    do: read(rest, number + 1, rows, count)

  defp read(<<space, rest::binary>>, number, rows, count) when space in @spaces,
    do: read(rest, number, rows, count)

  defp read(_content, _number, _rows, @max_lines), do: {:error, :too_many_lines}

  defp read(content, number, rows, count) do
    {line, rest} = next_line(content)

    case next_record(line, rows) do
      {:ok, record} -> read(rest, number + 1, [Map.put(record, :line, number) | rows], count + 1)
      {:error, reason} -> {:error, {:invalid_line, number, reason}}
    end
  end

  defp next_line(content) do
    case :binary.split(content, "\n") do
      [line, rest] -> {line, rest}
      [line] -> {line, ""}
    end
  end

  # The record of a line, after the rows read before it, last first. A line too
  # long is not decoded, since a JSON takes many times its size in memory.
  defp next_record(line, _rows) when byte_size(line) > @max_line_bytes,
    do: {:error, :line_too_long}

  defp next_record(line, rows) do
    case {ImportRecord.parse(line), rows} do
      {{:ok, %{record: :customer}}, [%{record: :operation} | _rows]} ->
        {:error, :customer_after_operation}

      {result, _rows} ->
        result
    end
  end
end
