defmodule LoyaltyEngineApi.Members.Params do
  @moduledoc """
  Parses a member creation document into the values the `Accounts` facade
  expects. The domain validates the values themselves; query parameters are
  parsed by `LoyaltyEngineApi.JsonApi.Query`.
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
end
