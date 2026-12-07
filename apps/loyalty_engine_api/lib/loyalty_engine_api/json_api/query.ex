defmodule LoyaltyEngineApi.JsonApi.Query do
  @moduledoc """
  Parses JSON:API query parameters (D18). An unknown query parameter is a bad
  request, as D17 requires.
  """

  @doc """
  Parses the `page[number]` and `page[size]` query parameters into integers.
  Any other query parameter is rejected.
  """
  @spec page(map()) ::
          {:ok, %{optional(:number) => integer(), optional(:size) => integer()}}
          | {:error, :bad_request}
  def page(query) when map_size(query) == 0, do: {:ok, %{}}

  def page(%{"page" => %{} = page} = query) when map_size(query) == 1 do
    Enum.reduce_while(page, {:ok, %{}}, fn {key, value}, {:ok, acc} ->
      with {:ok, key} <- page_key(key), {:ok, value} <- integer(value) do
        {:cont, {:ok, Map.put(acc, key, value)}}
      else
        :error -> {:halt, {:error, :bad_request}}
      end
    end)
  end

  def page(_query), do: {:error, :bad_request}

  @doc """
  Parses the page as `page/1` does and optional filters on the given fields,
  each a text that is not blank, such as `filter[email]` (D54): it becomes
  `%{email: text}`. Any other query parameter or filter is rejected.
  """
  @spec page_and_filter(map(), atom() | [atom()]) ::
          {:ok, %{optional(:number | :size) => integer()}, %{optional(atom()) => String.t()}}
          | {:error, :bad_request}
  def page_and_filter(query, fields) do
    {filter, rest} = Map.pop(query, "filter", %{})

    with {:ok, filter} <- filters(filter, List.wrap(fields)),
         {:ok, page} <- page(rest),
         do: {:ok, page, filter}
  end

  defp filters(%{} = filter, fields) do
    names = Map.new(fields, &{Atom.to_string(&1), &1})

    Enum.reduce_while(filter, {:ok, %{}}, fn {name, value}, {:ok, acc} ->
      case filter_value(names, name, value) do
        {:ok, field, text} -> {:cont, {:ok, Map.put(acc, field, text)}}
        :error -> {:halt, {:error, :bad_request}}
      end
    end)
  end

  defp filters(_filter, _fields), do: {:error, :bad_request}

  # A filter on an allowed field, whose value is a text that is not blank.
  defp filter_value(names, name, value) when is_binary(value) do
    with {:ok, field} <- Map.fetch(names, name),
         false <- String.trim(value) == "",
         do: {:ok, field, value},
         else: (_other -> :error)
  end

  defp filter_value(_names, _name, _value), do: :error

  @doc "Accepts only a request without query parameters."
  @spec none(map()) :: :ok | {:error, :bad_request}
  def none(query) when map_size(query) == 0, do: :ok
  def none(_query), do: {:error, :bad_request}

  defp page_key("number"), do: {:ok, :number}
  defp page_key("size"), do: {:ok, :size}
  defp page_key(_key), do: :error

  defp integer(value) when is_binary(value) do
    case Integer.parse(value) do
      {integer, ""} -> {:ok, integer}
      _other -> :error
    end
  end

  defp integer(_value), do: :error
end
