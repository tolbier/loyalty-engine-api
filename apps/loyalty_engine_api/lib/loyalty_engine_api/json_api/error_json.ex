defmodule LoyaltyEngineApi.JsonApi.ErrorJSON do
  @moduledoc """
  Renders errors that the endpoint raises on JSON requests, as configured in
  `config/config.exs`. It returns the status message, for example "Not Found"
  for `404.json`.
  """

  @spec render(String.t(), map()) :: %{errors: %{detail: String.t()}}
  def render(template, _assigns) do
    %{errors: %{detail: Phoenix.Controller.status_message_from_template(template)}}
  end
end
