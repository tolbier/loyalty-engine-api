defmodule LoyaltyEngine.Accounts.UseCases.ListMembers do
  @moduledoc """
  Use case that lists members one page at a time, in a stable order by
  insertion.
  """

  alias LoyaltyEngine.Accounts.Member
  alias LoyaltyEngine.Accounts.Ports.MemberLister
  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Page

  @typedoc "The members of a page, the total number of members, and the page."
  @type listing :: %{entries: [Member.t()], total: non_neg_integer(), page: Page.t()}

  @doc """
  Validates the page with `Page.new/1` and lists it through the `member_lister`
  configured for `LoyaltyEngine.Accounts`.
  """
  @spec call(term()) :: {:ok, listing()} | {:error, :invalid_page}
  def call(page_attrs) do
    with {:ok, page} <- Page.new(page_attrs) do
      {:ok, Map.put(member_lister().list(page), :page, page)}
    end
  end

  @spec member_lister() :: MemberLister.t()
  defp member_lister, do: Config.fetch!(LoyaltyEngine.Accounts, :member_lister)
end
