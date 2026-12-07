defmodule LoyaltyEngine.Members.UseCases.BrowseMembers do
  @moduledoc """
  Use case of the operator's views of every member (D49): it lists and
  fetches members across partners, with all their enrolments, and counts the
  enrolments of partners.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Infrastructure.PublicId
  alias LoyaltyEngine.Members.Member
  alias LoyaltyEngine.Members.Ports.MemberCatalog

  @typedoc "Narrows the members: by email (D54), and by the public id of a partner that enrolled them."
  @type filter :: %{optional(:email) => String.t(), optional(:partner_id) => term()}

  @typedoc "The members of a page, their total, and the page."
  @type listing :: %{entries: [Member.t()], total: non_neg_integer(), page: Page.t()}

  @doc """
  Validates the page with `Page.new/1` and lists it through the
  `member_catalog`, narrowed by the filter (D54). A partner id that is not a
  UUID matches no member.
  """
  @spec list(term(), filter()) :: {:ok, listing()} | {:error, :invalid_page}
  def list(page_attrs, filter) do
    with {:ok, page} <- Page.new(page_attrs) do
      case catalog_filter(filter) do
        {:ok, filter} -> {:ok, Map.put(member_catalog().list_members(page, filter), :page, page)}
        :none -> {:ok, %{entries: [], total: 0, page: page}}
      end
    end
  end

  defp catalog_filter(%{partner_id: id} = filter) do
    case PublicId.cast(id) do
      {:ok, uuid} -> {:ok, %{filter | partner_id: uuid}}
      {:error, :not_found} -> :none
    end
  end

  defp catalog_filter(filter), do: {:ok, filter}

  @doc "Fetches any member by public id; an id that is not a UUID is not found."
  @spec fetch(term()) :: {:ok, Member.t()} | {:error, :not_found}
  def fetch(member_id) do
    with {:ok, uuid} <- PublicId.cast(member_id), do: member_catalog().fetch_member(uuid)
  end

  @doc "The number of enrolments of each given partner, `0` for one without any."
  @spec count_by_partners([Ecto.UUID.t()]) :: %{Ecto.UUID.t() => non_neg_integer()}
  def count_by_partners(partner_ids) do
    counts = member_catalog().count_by_partners(partner_ids)
    Map.new(partner_ids, &{&1, Map.get(counts, &1, 0)})
  end

  @doc "The number of members, through the `member_catalog`."
  @spec count() :: non_neg_integer()
  def count, do: member_catalog().count_members()

  @spec member_catalog() :: MemberCatalog.t()
  defp member_catalog, do: Config.fetch!(LoyaltyEngine.Members, :member_catalog)
end
