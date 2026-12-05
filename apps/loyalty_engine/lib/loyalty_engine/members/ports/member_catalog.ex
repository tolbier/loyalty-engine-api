defmodule LoyaltyEngine.Members.Ports.MemberCatalog do
  @moduledoc """
  Outbound port of the operator's views of every member (D49): it lists and
  fetches members across partners, each with all their enrolments, and counts
  the enrolments of partners.
  """

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Members.Member

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Returns a page of every member, in the order of creation, each with their
  enrolments, and the total number of members.
  """
  @callback list_all(Page.t()) :: Page.result(Member.t())

  @doc "Returns the member with the public id and their enrolments, or `{:error, :not_found}`."
  @callback fetch_any(Ecto.UUID.t()) :: {:ok, Member.t()} | {:error, :not_found}

  @doc "Returns the number of enrolments of each given partner that has any."
  @callback count_by_partners([Ecto.UUID.t()]) :: %{Ecto.UUID.t() => pos_integer()}

  @doc "Returns the number of members, each counted once however many partners enrolled them."
  @callback count() :: non_neg_integer()
end
