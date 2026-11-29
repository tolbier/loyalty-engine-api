defmodule LoyaltyEngineApi.JsonApi.ErrorJSON do
  @moduledoc """
  Renders errors that the endpoint raises on JSON requests, as configured in
  `config/config.exs`, as a JSON:API error document (D17). For example,
  `404.json` renders a `not_found` error.
  """

  alias LoyaltyEngineApi.JsonApi.Error

  @spec render(String.t(), map()) :: %{errors: [Error.t()]}
  def render(template, _assigns) do
    status = template |> String.split(".") |> hd() |> String.to_integer()
    %{errors: [Error.new(status)]}
  end
end
