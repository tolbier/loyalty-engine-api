defmodule LoyaltyEngine.Members.Ports.MemberLister do
  @moduledoc "Outbound port that lists members, one page at a time."

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Members.Member

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Returns the members of a page, in a stable order by insertion, and the total
  number of members.
  """
  @callback list(Page.t()) :: Page.result(Member.t())
end
