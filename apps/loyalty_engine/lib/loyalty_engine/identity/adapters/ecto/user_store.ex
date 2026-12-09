defmodule LoyaltyEngine.Identity.Adapters.Ecto.UserStore do
  @moduledoc """
  Ecto store of users, which implements the `UserRegistrar`,
  `UserDirectory`, and `OperatorRoster` ports. The unique index on
  `lower(email)` rejects an email taken in any case. Every user it returns
  has their links to members loaded (D67).
  """

  @behaviour LoyaltyEngine.Identity.Ports.UserRegistrar
  @behaviour LoyaltyEngine.Identity.Ports.OperatorRoster
  @behaviour LoyaltyEngine.Identity.Ports.UserDirectory

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Identity.MemberLink
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken
  alias LoyaltyEngine.Infrastructure.Repo

  @impl true
  @spec register(Ecto.Changeset.t()) ::
          {:ok, User.t()} | {:error, :email_taken | :partner_not_found}
  def register(changeset) do
    case Repo.insert(changeset) do
      {:ok, user} -> {:ok, %{user | member_links: []}}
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
        order_by: [asc: user.inserted_at, asc: user.id],
        preload: [member_links: ^by_link()]
    )
  end

  @impl true
  @spec list_operators() :: [User.t()]
  def list_operators do
    Repo.all(
      from user in User,
        where: user.operator,
        order_by: [asc: user.inserted_at, asc: user.id],
        preload: [member_links: ^by_link()]
    )
  end

  @impl true
  @spec grant_operator(String.t()) :: {:ok, User.t()} | {:error, :email_taken | :not_found}
  def grant_operator(email) do
    by_email =
      from user in User, where: fragment("lower(?)", user.email) == ^String.downcase(email)

    roleless =
      from user in by_email, where: not user.operator and is_nil(user.partner_id), select: user

    case Repo.update_all(roleless, set: [operator: true, updated_at: DateTime.utc_now()]) do
      {1, [user]} -> {:ok, with_links(user)}
      {0, []} -> if Repo.exists?(by_email), do: {:error, :email_taken}, else: {:error, :not_found}
    end
  end

  @impl true
  @spec lock_operators([Ecto.UUID.t()]) :: [User.t()]
  def lock_operators(public_ids) do
    Repo.all(
      from user in User,
        where: user.public_id in ^public_ids and user.operator,
        order_by: user.id,
        lock: "FOR UPDATE",
        preload: [member_links: ^by_link()]
    )
  end

  @impl true
  @spec revoke_operator(User.t()) :: User.t()
  def revoke_operator(%User{id: id}) do
    Repo.delete_all(from token in UserToken, where: token.user_id == ^id)

    {1, [user]} =
      Repo.update_all(
        from(user in User, where: user.id == ^id, select: user),
        set: [operator: false, updated_at: DateTime.utc_now()]
      )

    with_links(user)
  end

  defp with_links(user), do: Repo.preload(user, member_links: by_link())

  defp by_link, do: from(link in MemberLink, order_by: link.id)
end
