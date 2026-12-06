defmodule LoyaltyEngine.Members.UseCases.ListMembers do
  @moduledoc """
  Use case that lists a partner's enrolled members one page at a time, in a
  stable order by enrolment.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Infrastructure.PublicId
  alias LoyaltyEngine.Members.Enrolment
  alias LoyaltyEngine.Members.Ports.MemberDirectory

  @typedoc "The enrolments of a page, the partner's total, and the page."
  @type listing :: %{entries: [Enrolment.t()], total: non_neg_integer(), page: Page.t()}

  @doc """
  Validates the page with `Page.new/1` and lists it through the `member_directory`
  configured for `LoyaltyEngine.Members`. A partner id that is not a UUID has
  no members.
  """
  @spec call(term(), term()) :: {:ok, listing()} | {:error, :invalid_page}
  def call(partner_id, page_attrs) do
    with {:ok, page} <- Page.new(page_attrs) do
      listing =
        case PublicId.cast(partner_id) do
          {:ok, uuid} -> member_directory().list_enrolments(uuid, page)
          {:error, :not_found} -> %{entries: [], total: 0}
        end

      {:ok, Map.put(listing, :page, page)}
    end
  end

  @spec member_directory() :: MemberDirectory.t()
  defp member_directory, do: Config.fetch!(LoyaltyEngine.Members, :member_directory)
end
