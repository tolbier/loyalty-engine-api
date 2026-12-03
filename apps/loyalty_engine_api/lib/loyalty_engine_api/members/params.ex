defmodule LoyaltyEngineApi.Members.Params do
  @moduledoc """
  Parses a member creation document into the values the `Members` facade
  expects. The domain validates the values themselves; query parameters are
  parsed by `LoyaltyEngineApi.JsonApi.Query`.
  """

  alias LoyaltyEngineApi.JsonApi.Document

  @doc """
  Parses a member creation document into its `name` and `email` attributes.
  A missing attribute is `nil`, so the domain reports it as required.
  """
  @spec creation(map()) :: {:ok, %{name: term(), email: term()}} | {:error, Document.error()}
  def creation(params) do
    with {:ok, attributes} <- Document.attributes(params, "members") do
      {:ok, %{name: attributes["name"], email: attributes["email"]}}
    end
  end
end
