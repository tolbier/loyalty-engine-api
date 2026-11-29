defmodule LoyaltyEngine.Accounts.Adapters.Ecto.MemberStore do
  @moduledoc """
  Ecto store of members, which implements the `MemberRegistrar`,
  `MemberLister`, and `MemberFetcher` ports. It translates the unique email
  index into `{:error, :email_taken}` and lists members by internal id.
  """

  @behaviour LoyaltyEngine.Accounts.Ports.MemberRegistrar
  @behaviour LoyaltyEngine.Accounts.Ports.MemberLister
  @behaviour LoyaltyEngine.Accounts.Ports.MemberFetcher

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Accounts.Member
  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Infrastructure.Repo

  @impl true
  @spec register(Ecto.Changeset.t()) :: {:ok, Member.t()} | {:error, :email_taken}
  def register(changeset) do
    case Repo.insert(changeset) do
      {:ok, member} -> {:ok, member}
      {:error, %Ecto.Changeset{errors: [email: _unique]}} -> {:error, :email_taken}
    end
  end

  @impl true
  @spec list(Page.t()) :: Page.result(Member.t())
  def list(page) do
    entries =
      Repo.all(from m in Member, order_by: m.id, limit: ^page.size, offset: ^Page.offset(page))

    %{entries: entries, total: Repo.aggregate(Member, :count)}
  end

  @impl true
  @spec fetch(Ecto.UUID.t()) :: {:ok, Member.t()} | {:error, :not_found}
  def fetch(public_id) do
    case Repo.get_by(Member, public_id: public_id) do
      %Member{} = member -> {:ok, member}
      nil -> {:error, :not_found}
    end
  end
end
