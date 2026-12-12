defmodule LoyaltyEngineApi.Users.JSON do
  @moduledoc """
  Renders the current user as a JSON:API `users` resource, with their email
  and roles, and their personal tokens as `personalTokens` resources (D42).
  A token's secret is rendered only when it is created.
  """

  use LoyaltyEngineApi, :verified_routes

  alias LoyaltyEngine.Identity
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken

  @doc "A document with the user, and the CSRF token of their session when they have one."
  @spec show(User.t(), String.t() | nil) :: map()
  def show(user, nil), do: %{data: user_resource(user)}
  def show(user, csrf_token), do: %{data: user_resource(user), meta: %{csrfToken: csrf_token}}

  @doc "A document with the user's personal tokens."
  @spec tokens([UserToken.t()]) :: map()
  def tokens(tokens), do: %{data: Enum.map(tokens, &token_resource/1)}

  @doc "A document with a new personal token and its secret, shown only now."
  @spec created_token(UserToken.t(), String.t()) :: map()
  def created_token(token, secret),
    do: %{data: update_in(token_resource(token).attributes, &Map.put(&1, :token, secret))}

  @doc "A document with the users of a partner, which have no path of their own."
  @spec partner_users([User.t()]) :: map()
  def partner_users(users), do: %{data: Enum.map(users, &Map.delete(user_resource(&1), :links))}

  @doc "A document with a user invited to a partner, which has no path of its own."
  @spec invited(User.t()) :: map()
  def invited(user), do: %{data: Map.delete(user_resource(user), :links)}

  @doc "The path of a personal token."
  @spec token_path(UserToken.t()) :: String.t()
  def token_path(token), do: ~p"/api/v1/me/tokens/#{token.public_id}"

  defp user_resource(user) do
    %{
      type: "users",
      id: user.public_id,
      attributes: %{email: user.email, roles: user |> Identity.roles() |> Enum.map(&to_string/1)},
      links: %{self: ~p"/api/v1/me"}
    }
  end

  defp token_resource(token) do
    %{
      type: "personalTokens",
      id: token.public_id,
      attributes: %{name: token.name, insertedAt: token.inserted_at, expiresAt: token.expires_at}
    }
  end
end
