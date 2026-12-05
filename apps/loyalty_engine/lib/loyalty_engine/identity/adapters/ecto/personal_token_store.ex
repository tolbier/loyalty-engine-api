defmodule LoyaltyEngine.Identity.Adapters.Ecto.PersonalTokenStore do
  @moduledoc """
  Ecto store of personal tokens, which implements the `PersonalTokenStorer`
  port. A user lists and deletes only their own tokens.
  """

  @behaviour LoyaltyEngine.Identity.Ports.PersonalTokenStorer

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Identity.Adapters.Ecto.Tokens
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken
  alias LoyaltyEngine.Infrastructure.Repo

  @impl true
  @spec insert(User.t(), binary(), String.t()) :: {:ok, UserToken.t()}
  def insert(user, hash, name), do: Tokens.insert(user, :personal, hash, name)

  @impl true
  @spec fetch_user(binary()) :: {:ok, User.t()} | {:error, :not_found}
  def fetch_user(hash), do: Tokens.fetch_user(:personal, hash, nil)

  @impl true
  @spec list(User.t()) :: [UserToken.t()]
  def list(%User{} = user), do: Repo.all(from t in owned(user), order_by: t.id)

  @impl true
  @spec delete(User.t(), Ecto.UUID.t()) :: :ok | {:error, :not_found}
  def delete(%User{} = user, public_id) do
    case Repo.delete_all(from t in owned(user), where: t.public_id == ^public_id) do
      {1, _deleted} -> :ok
      {0, _deleted} -> {:error, :not_found}
    end
  end

  defp owned(%User{id: user_id}),
    do: from(t in UserToken, where: t.user_id == ^user_id and t.context == :personal)
end
