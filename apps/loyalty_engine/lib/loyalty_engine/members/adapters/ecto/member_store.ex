defmodule LoyaltyEngine.Members.Adapters.Ecto.MemberStore do
  @moduledoc """
  Ecto store of members and their enrolments, which implements the
  `MemberEnroller` and `MemberDirectory` ports. It links a
  member by email with an insert that does nothing on the unique email index,
  translates the enrolment indexes into errors, and reads a partner's members
  only through its enrolments (D46).
  """

  @behaviour LoyaltyEngine.Members.Ports.MemberEnroller
  @behaviour LoyaltyEngine.Members.Ports.MemberDirectory

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Members.Enrolment
  alias LoyaltyEngine.Members.Member
  alias LoyaltyEngine.Members.Ports.MemberEnroller

  @impl true
  @spec link_member(String.t()) :: {:ok, Member.t(), MemberEnroller.link()}
  def link_member(email) do
    inserted =
      Repo.insert!(%Member{email: email},
        on_conflict: :nothing,
        conflict_target: {:unsafe_fragment, "(lower(email))"}
      )

    case inserted do
      %Member{id: nil} -> {:ok, Repo.one!(by_email(email)), :existing}
      %Member{} = member -> {:ok, member, :created}
    end
  end

  @impl true
  @spec enrol(Ecto.Changeset.t(), Member.t()) ::
          {:ok, Enrolment.t()} | {:error, MemberEnroller.error()}
  def enrol(changeset, member) do
    case changeset |> Ecto.Changeset.put_assoc(:member, member) |> Repo.insert() do
      {:ok, enrolment} ->
        {:ok, enrolment}

      {:error, %Ecto.Changeset{errors: [customer_reference: _]}} ->
        {:error, :customer_reference_taken}

      {:error, %Ecto.Changeset{errors: [member_id: _]}} ->
        {:error, :already_enrolled}
    end
  end

  @impl true
  @spec list(Ecto.UUID.t(), Page.t()) :: Page.result(Enrolment.t())
  def list(partner_id, page) do
    entries =
      Repo.all(
        from e in of_partner(partner_id),
          order_by: e.id,
          limit: ^page.size,
          offset: ^Page.offset(page),
          preload: :member
      )

    %{entries: entries, total: Repo.aggregate(of_partner(partner_id), :count)}
  end

  @impl true
  @spec fetch(Ecto.UUID.t(), Ecto.UUID.t()) :: {:ok, Enrolment.t()} | {:error, :not_found}
  def fetch(partner_id, member_id) do
    query =
      from e in of_partner(partner_id),
        join: m in assoc(e, :member),
        where: m.public_id == ^member_id,
        preload: [member: m]

    case Repo.one(query) do
      %Enrolment{} = enrolment -> {:ok, enrolment}
      nil -> {:error, :not_found}
    end
  end

  defp of_partner(partner_id), do: from(e in Enrolment, where: e.partner_id == ^partner_id)

  defp by_email(email),
    do: from(m in Member, where: fragment("lower(?)", m.email) == fragment("lower(?)", ^email))
end
