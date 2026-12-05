defmodule LoyaltyEngine.Identity.Adapters.Ecto.Tokens do
  @moduledoc """
  Queries on `users_tokens` shared by the token stores, each of which owns
  one context of token.
  """

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken
  alias LoyaltyEngine.Infrastructure.Repo

  @doc "Stores a token of a context."
  @spec insert(User.t(), UserToken.context(), binary(), String.t() | nil) :: {:ok, UserToken.t()}
  def insert(%User{id: user_id}, context, hash, name \\ nil) do
    {:ok, _token} =
      Repo.insert(%UserToken{user_id: user_id, context: context, token_hash: hash, name: name})
  end

  @doc "The tokens of a context and hash, issued at or after `valid_since` unless it is `nil`."
  @spec valid(UserToken.context(), binary(), DateTime.t() | nil) :: Ecto.Query.t()
  def valid(context, hash, nil),
    do: from(t in UserToken, where: t.context == ^context and t.token_hash == ^hash)

  def valid(context, hash, valid_since),
    do: from(t in valid(context, hash, nil), where: t.inserted_at >= ^valid_since)

  @doc "The user of a valid token."
  @spec fetch_user(UserToken.context(), binary(), DateTime.t() | nil) ::
          {:ok, User.t()} | {:error, :not_found}
  def fetch_user(context, hash, valid_since) do
    query = from t in valid(context, hash, valid_since), join: u in assoc(t, :user), select: u

    case Repo.one(query) do
      %User{} = user -> {:ok, user}
      nil -> {:error, :not_found}
    end
  end
end
