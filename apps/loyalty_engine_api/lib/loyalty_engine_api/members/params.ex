defmodule LoyaltyEngineApi.Members.Params do
  @moduledoc """
  Parses the members requests into the values the `Accounts` facade expects. It
  checks the JSON:API document and the query parameters; the domain validates
  the values themselves.
  """

  @typedoc "Why a request cannot reach the domain."
  @type error :: :bad_request | :conflict | :client_generated_id

  @doc """
  Parses a member creation document into its `name` and `email` attributes.
  A missing attribute is `nil`, so the domain reports it as required.
  """
  @spec creation(map()) :: {:ok, %{name: term(), email: term()}} | {:error, error()}
  def creation(%{"data" => %{"type" => "members", "id" => _id}}),
    do: {:error, :client_generated_id}

  def creation(%{"data" => %{"type" => "members"} = data}) do
    case Map.get(data, "attributes", %{}) do
      %{} = attributes -> {:ok, %{name: attributes["name"], email: attributes["email"]}}
      _other -> {:error, :bad_request}
    end
  end

  def creation(%{"data" => %{"type" => type}}) when is_binary(type), do: {:error, :conflict}
  def creation(_params), do: {:error, :bad_request}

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

  @doc "Accepts only a request without query parameters."
  @spec no_query(map()) :: :ok | {:error, :bad_request}
  def no_query(query) when map_size(query) == 0, do: :ok
  def no_query(_query), do: {:error, :bad_request}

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
