defmodule LoyaltyEngineApi.JsonApi.Document do
  @moduledoc """
  Reads the primary data of a request document (D17): the resource must have
  the expected `type` and no client-generated `id`. `JsonApi.Response`
  answers its errors.
  """

  @typedoc "Why a request document cannot be read."
  @type error :: :bad_request | {:conflict, String.t()} | :client_generated_id

  @doc """
  Returns the attributes of a document's resource of the given type, `%{}`
  when it has none.
  """
  @spec attributes(map(), String.t()) :: {:ok, map()} | {:error, error()}
  def attributes(%{"data" => %{"type" => type, "id" => _id}}, type),
    do: {:error, :client_generated_id}

  def attributes(%{"data" => %{"type" => type} = data}, type) do
    case Map.get(data, "attributes", %{}) do
      %{} = attributes -> {:ok, attributes}
      _other -> {:error, :bad_request}
    end
  end

  def attributes(%{"data" => %{"type" => other}}, type) when is_binary(other),
    do: {:error, {:conflict, type}}

  def attributes(_params, _type), do: {:error, :bad_request}
end
