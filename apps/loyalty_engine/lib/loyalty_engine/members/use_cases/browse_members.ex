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

  @typedoc "The members of a page, their total, and the page."
  @type listing :: %{entries: [Member.t()], total: non_neg_integer(), page: Page.t()}

  @doc """
  Validates the page with `Page.new/1` and lists it through the
  `member_catalog`, narrowed by the filter (D54).
  """
  @spec list(term(), MemberCatalog.filter()) :: {:ok, listing()} | {:error, :invalid_page}
  def list(page_attrs, filter) do
    with {:ok, page} <- Page.new(page_attrs),
         do: {:ok, Map.put(member_catalog().list_members(page, filter), :page, page)}
  end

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
