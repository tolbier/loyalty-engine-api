defmodule LoyaltyEngine.Accounts.Adapters.Ecto.MemberStore do
  @moduledoc """
  Ecto store of members, which implements the `MemberRegistrar` port. It
  translates the unique email index into `{:error, :email_taken}`.
  """

  @behaviour LoyaltyEngine.Accounts.Ports.MemberRegistrar

  alias LoyaltyEngine.Accounts.Member
  alias LoyaltyEngine.Infrastructure.Repo

  @impl true
  @spec register(Ecto.Changeset.t()) :: {:ok, Member.t()} | {:error, :email_taken}
  def register(changeset) do
    case Repo.insert(changeset) do
      {:ok, member} -> {:ok, member}
      {:error, %Ecto.Changeset{errors: [email: _unique]}} -> {:error, :email_taken}
    end
  end
end
