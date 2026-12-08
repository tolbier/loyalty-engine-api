defmodule LoyaltyEngineApi.Operator.Operators.JSON do
  @moduledoc """
  Renders operators as JSON:API `users` resources (D64): their email, whether
  they are still `invited` or already `active`, by whether they ever signed
  in, and when they last did and were added.
  """

  alias LoyaltyEngine.Identity.User

  @doc "A document with the operators."
  @spec index([User.t()]) :: map()
  def index(operators), do: %{data: Enum.map(operators, &resource/1)}

  @doc "A document with one operator."
  @spec show(User.t()) :: map()
  def show(operator), do: %{data: resource(operator)}

  defp resource(operator) do
    %{
      type: "users",
      id: operator.public_id,
      attributes: %{
        email: operator.email,
        status: status(operator),
        lastSignedInAt: operator.last_signed_in_at,
        insertedAt: operator.inserted_at
      }
    }
  end

  defp status(%{last_signed_in_at: nil}), do: "invited"
  defp status(_operator), do: "active"
end
