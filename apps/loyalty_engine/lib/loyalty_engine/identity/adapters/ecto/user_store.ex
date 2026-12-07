defmodule LoyaltyEngine.Identity.Adapters.Ecto.UserStore do
  @moduledoc """
  Ecto store of users, which implements the `UserRegistrar` and
  `UserDirectory` ports. The unique
  index on `lower(email)` rejects an email taken in any case.
  """

  @behaviour LoyaltyEngine.Identity.Ports.UserRegistrar
  @behaviour LoyaltyEngine.Identity.Ports.UserDirectory

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Infrastructure.Repo

  @impl true
  @spec register(Ecto.Changeset.t()) ::
          {:ok, User.t()} | {:error, :email_taken | :partner_not_found}
  def register(changeset) do
    case Repo.insert(changeset) do
      {:ok, user} -> {:ok, user}
      {:error, %Ecto.Changeset{errors: [email: _unique]}} -> {:error, :email_taken}
      {:error, %Ecto.Changeset{errors: [partner_id: _foreign]}} -> {:error, :partner_not_found}
    end
  end

  @impl true
  @spec list_users_by_partner(Ecto.UUID.t()) :: [User.t()]
  def list_users_by_partner(partner_id) do
    Repo.all(
      from user in User,
        where: user.partner_id == ^partner_id,
        order_by: [asc: user.inserted_at, asc: user.id]
    )
  end
end
