defmodule LoyaltyEngineApi.Operator.Partners.Params do
  @moduledoc """
  Parses a partner onboarding document into the values that
  `LoyaltyEngine.Partners.onboard/2` expects (D51). The domain validates the
  values themselves.
  """

  alias LoyaltyEngineApi.JsonApi.Document

  @typedoc "The onboarding values; a missing attribute is `nil`."
  @type onboarding :: %{name: term(), program_name: term(), currency: term(), user_email: term()}

  @doc "Parses the `name`, `programName`, `currency`, and `userEmail` attributes."
  @spec onboarding(map()) :: {:ok, onboarding()} | {:error, Document.error()}
  def onboarding(params) do
    with {:ok, attributes} <- Document.attributes(params, "partners") do
      {:ok,
       %{
         name: attributes["name"],
         program_name: attributes["programName"],
         currency: attributes["currency"],
         user_email: attributes["userEmail"]
       }}
    end
  end
end
