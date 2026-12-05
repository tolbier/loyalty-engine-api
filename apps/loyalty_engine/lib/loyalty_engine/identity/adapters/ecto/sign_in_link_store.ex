defmodule LoyaltyEngine.Identity.Adapters.Ecto.SignInLinkStore do
  @moduledoc """
  Ecto store of sign-in link tokens, which implements the `SignInLinkStorer`
  port. Redeeming deletes the token with one `DELETE ... RETURNING`, so two
  requests cannot both use it.
  """

  @behaviour LoyaltyEngine.Identity.Ports.SignInLinkStorer

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Identity.Adapters.Ecto.Tokens
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Infrastructure.Repo

  @impl true
  @spec insert(User.t(), binary()) :: :ok
  def insert(user, hash) do
    {:ok, _token} = Tokens.insert(user, :sign_in_link, hash)
    :ok
  end

  @impl true
  @spec redeem(binary(), DateTime.t()) :: {:ok, User.t()} | {:error, :not_found}
  def redeem(hash, valid_since) do
    query = from t in Tokens.valid(:sign_in_link, hash, valid_since), select: t.user_id

    case Repo.delete_all(query) do
      {1, [user_id]} -> {:ok, Repo.get!(User, user_id)}
      {0, []} -> {:error, :not_found}
    end
  end
end
