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
  Parses the page as `page/1` does and an optional filter on one field, a
  text that is not blank, such as `filter[email]` (D54): it becomes
  `%{email: text}`. Any other query parameter or filter is rejected.
  """
  @spec page_and_filter(map(), atom()) ::
          {:ok, %{optional(:number | :size) => integer()}, %{optional(atom()) => String.t()}}
          | {:error, :bad_request}
  def page_and_filter(query, field) do
    {filter, rest} = Map.pop(query, "filter", %{})

    with {:ok, filter} <- one_filter(filter, field),
         {:ok, page} <- page(rest),
         do: {:ok, page, filter}
  end

  defp one_filter(filter, _field) when map_size(filter) == 0, do: {:ok, %{}}

  defp one_filter(filter, field) when map_size(filter) == 1 do
    case Map.fetch(filter, Atom.to_string(field)) do
      {:ok, value} when is_binary(value) ->
        if String.trim(value) == "", do: {:error, :bad_request}, else: {:ok, %{field => value}}

      _other ->
        {:error, :bad_request}
    end
  end

  defp one_filter(_filter, _field), do: {:error, :bad_request}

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
