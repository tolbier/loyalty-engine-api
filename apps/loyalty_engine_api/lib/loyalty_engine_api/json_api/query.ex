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
  Parses the page as `page/1` does and `filter[email]`, a text that is not
  blank (D54). Any other query parameter or filter is rejected.
  """
  @spec page_and_email_filter(map()) ::
          {:ok, %{optional(:number) => integer(), optional(:size) => integer()},
           %{optional(:email) => String.t()}}
          | {:error, :bad_request}
  def page_and_email_filter(query) do
    {filter, rest} = Map.pop(query, "filter", %{})

    with {:ok, filter} <- email_filter(filter),
         {:ok, page} <- page(rest),
         do: {:ok, page, filter}
  end

  defp email_filter(filter) when map_size(filter) == 0, do: {:ok, %{}}

  defp email_filter(%{"email" => email} = filter)
       when map_size(filter) == 1 and is_binary(email) do
    if String.trim(email) == "", do: {:error, :bad_request}, else: {:ok, %{email: email}}
  end

  defp email_filter(_filter), do: {:error, :bad_request}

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
