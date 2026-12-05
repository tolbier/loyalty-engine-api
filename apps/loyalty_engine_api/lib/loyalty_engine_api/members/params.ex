defmodule LoyaltyEngineApi.Members.Params do
  @moduledoc """
  Parses a member enrolment document into the values the `Members` facade
  expects. The domain validates the values themselves; query parameters are
  parsed by `LoyaltyEngineApi.JsonApi.Query`.
  """

  alias LoyaltyEngineApi.JsonApi.Document

  @doc """
  Parses a member enrolment document into its `customerReference`, `name`,
  and `email` attributes. A missing attribute is `nil`, so the domain reports
  it as required.
  """
  @spec enrolment(map()) ::
          {:ok, %{customer_reference: term(), name: term(), email: term()}}
          | {:error, Document.error()}
  def enrolment(params) do
    with {:ok, attributes} <- Document.attributes(params, "members") do
      {:ok,
       %{
         customer_reference: attributes["customerReference"],
         name: attributes["name"],
         email: attributes["email"]
       }}
    end
  end
end
