defmodule LoyaltyEngine.Identity.Adapters.Ecto.UserStore do
  @moduledoc """
  Ecto store of users, which implements the `UserRegistrar` port. The unique
  index on `lower(email)` rejects an email taken in any case.
  """

  @behaviour LoyaltyEngine.Identity.Ports.UserRegistrar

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
end
