defmodule LoyaltyEngine.Members.Adapters.Ecto.MemberStore do
  @moduledoc """
  Ecto store of members and their enrolments, which implements the
  `MemberEnroller`, `MemberDirectory`, and `MemberCatalog` ports. It links a
  member by email with an insert that does nothing on the unique email index,
  translates the enrolment indexes into errors, and reads a partner's members
  only through its enrolments (D46); the operator reads every member with all
  their enrolments (D49).
  """

  @behaviour LoyaltyEngine.Members.Ports.MemberEnroller
  @behaviour LoyaltyEngine.Members.Ports.MemberDirectory
  @behaviour LoyaltyEngine.Members.Ports.MemberCatalog

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Members.Enrolment
  alias LoyaltyEngine.Members.Member
  alias LoyaltyEngine.Members.Ports.MemberCatalog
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
    # The member keeps the email, so the stored enrolment has none.
    changeset =
      changeset
      |> Ecto.Changeset.delete_change(:email)
      |> Ecto.Changeset.put_assoc(:member, member)

    case Repo.insert(changeset) do
      {:ok, enrolment} ->
        {:ok, enrolment}

      {:error, %Ecto.Changeset{errors: [customer_reference: _]}} ->
        {:error, :customer_reference_taken}

      {:error, %Ecto.Changeset{errors: [member_id: _]}} ->
        {:error, :already_enrolled}
    end
  end

  @impl true
  @spec rename(Ecto.Changeset.t()) :: {:ok, Enrolment.t()}
  def rename(changeset), do: {:ok, Repo.update!(changeset)}

  @impl true
  @spec list_enrolments(Ecto.UUID.t(), Page.t()) :: Page.result(Enrolment.t())
  def list_enrolments(partner_id, page) do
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
  @spec fetch_enrolment(Ecto.UUID.t(), Ecto.UUID.t()) ::
          {:ok, Enrolment.t()} | {:error, :not_found}
  def fetch_enrolment(partner_id, member_id) do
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

  @impl true
  @spec fetch_enrolment_by_reference(Ecto.UUID.t(), String.t()) ::
          {:ok, Enrolment.t()} | {:error, :not_found}
  def fetch_enrolment_by_reference(partner_id, reference) do
    query =
      from e in of_partner(partner_id),
        join: m in assoc(e, :member),
        where: e.customer_reference == ^reference,
        preload: [member: m]

    case Repo.one(query) do
      %Enrolment{} = enrolment -> {:ok, enrolment}
      nil -> {:error, :not_found}
    end
  end

  @impl true
  @spec list_enrolments_of(Ecto.UUID.t(), [Ecto.UUID.t()]) :: [Enrolment.t()]
  def list_enrolments_of(partner_id, member_ids) do
    Repo.all(
      from e in of_partner(partner_id),
        join: m in assoc(e, :member),
        where: m.public_id in ^member_ids,
        order_by: e.id,
        preload: [member: m]
    )
  end

  @impl true
  @spec list_members(Page.t(), MemberCatalog.filter()) :: Page.result(Member.t())
  def list_members(page, filter) do
    members = filtered(filter)

    entries =
      Repo.all(
        from m in members,
          order_by: m.id,
          limit: ^page.size,
          offset: ^Page.offset(page),
          preload: [enrolments: ^by_enrolment()]
      )

    %{entries: entries, total: Repo.aggregate(members, :count)}
  end

  defp filtered(filter), do: Enum.reduce(filter, Member, &narrowed/2)

  # The members whose email contains the text, in any case; `%`, `_`, and `\`
  # in it match themselves (D54).
  defp narrowed({:email, text}, members),
    do: from(m in members, where: ilike(m.email, ^"%#{escape_like(text)}%"))

  # The members the partner enrolled, each still with all their enrolments.
  defp narrowed({:partner_id, partner_id}, members),
    do: from(m in members, where: m.id in subquery(member_ids_of(partner_id)))

  defp member_ids_of(partner_id), do: from(e in of_partner(partner_id), select: e.member_id)

  defp escape_like(text), do: String.replace(text, ["\\", "%", "_"], &("\\" <> &1))

  @impl true
  @spec fetch_member(Ecto.UUID.t()) :: {:ok, Member.t()} | {:error, :not_found}
  def fetch_member(member_id) do
    query =
      from m in Member, where: m.public_id == ^member_id, preload: [enrolments: ^by_enrolment()]

    case Repo.one(query) do
      %Member{} = member -> {:ok, member}
      nil -> {:error, :not_found}
    end
  end

  @impl true
  @spec fetch_member_by_email(String.t()) :: {:ok, Member.t()} | {:error, :not_found}
  def fetch_member_by_email(email) do
    query = from m in Member, where: fragment("lower(?)", m.email) == ^String.downcase(email)

    case Repo.one(query) do
      %Member{} = member -> {:ok, member}
      nil -> {:error, :not_found}
    end
  end

  @impl true
  @spec count_by_partners([Ecto.UUID.t()]) :: %{Ecto.UUID.t() => pos_integer()}
  def count_by_partners(partner_ids) do
    from(e in Enrolment,
      where: e.partner_id in ^partner_ids,
      group_by: e.partner_id,
      select: {e.partner_id, count(e.id)}
    )
    |> Repo.all()
    |> Map.new()
  end

  @impl true
  @spec count_members() :: non_neg_integer()
  def count_members, do: Repo.aggregate(Member, :count)

  defp by_enrolment, do: from(e in Enrolment, order_by: e.id)

  defp of_partner(partner_id), do: from(e in Enrolment, where: e.partner_id == ^partner_id)

  defp by_email(email),
    do: from(m in Member, where: fragment("lower(?)", m.email) == fragment("lower(?)", ^email))
end
