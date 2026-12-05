defmodule LoyaltyEngine.Identity.Adapters.Ecto.SessionStore do
  @moduledoc "Ecto store of sessions, which implements the `SessionStorer` port."

  @behaviour LoyaltyEngine.Identity.Ports.SessionStorer

  alias LoyaltyEngine.Identity.Adapters.Ecto.Tokens
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Infrastructure.Repo

  @impl true
  @spec insert(User.t(), binary()) :: :ok
  def insert(user, hash) do
    {:ok, _token} = Tokens.insert(user, :session, hash)
    :ok
  end

  @impl true
  @spec fetch_user(binary(), DateTime.t()) :: {:ok, User.t()} | {:error, :not_found}
  def fetch_user(hash, valid_since), do: Tokens.fetch_user(:session, hash, valid_since)

  @impl true
  @spec delete(binary()) :: :ok
  def delete(hash) do
    Repo.delete_all(Tokens.valid(:session, hash, nil))
    :ok
  end
end
