defmodule LoyaltyEngine.Members.UseCases.ListMembers do
  @moduledoc """
  Use case that lists members one page at a time, in a stable order by
  insertion.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Members.Member
  alias LoyaltyEngine.Members.Ports.MemberLister

  @typedoc "The members of a page, the total number of members, and the page."
  @type listing :: %{entries: [Member.t()], total: non_neg_integer(), page: Page.t()}

  @doc """
  Validates the page with `Page.new/1` and lists it through the `member_store`
  configured for `LoyaltyEngine.Members`.
  """
  @spec call(term()) :: {:ok, listing()} | {:error, :invalid_page}
  def call(page_attrs) do
    with {:ok, page} <- Page.new(page_attrs) do
      {:ok, Map.put(member_store().list(page), :page, page)}
    end
  end

  @spec member_store() :: MemberLister.t()
  defp member_store, do: Config.fetch!(LoyaltyEngine.Members, :member_store)
end
