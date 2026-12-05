defmodule LoyaltyEngine.Identity.Adapters.Ecto.UserStore do
  @moduledoc """
  Ecto store of users, which implements the `UserRegistrar` and `UserFinder`
  ports. Emails are compared without regard to case, as the unique index on
  `lower(email)` does.
  """

  @behaviour LoyaltyEngine.Identity.Ports.UserRegistrar
  @behaviour LoyaltyEngine.Identity.Ports.UserFinder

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
  @spec fetch_by_email(String.t()) :: {:ok, User.t()} | {:error, :not_found}
  def fetch_by_email(email) do
    case Repo.one(from u in User, where: fragment("lower(?)", u.email) == ^String.downcase(email)) do
      %User{} = user -> {:ok, user}
      nil -> {:error, :not_found}
    end
  end
end
