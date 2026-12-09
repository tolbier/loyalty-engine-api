defmodule LoyaltyEngine.Members.Ports.MemberCatalog do
  @moduledoc """
  Outbound port of the operator's views of every member (D49): it lists and
  fetches members across partners, each with all their enrolments, counts the
  enrolments of partners, and finds the member of an email (D67).
  """

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Members.Member

  @typedoc "A module that implements this port."
  @type t :: module()

  @typedoc """
  Narrows the members: `email`, a text their email contains, in any case
  (D54), and `partner_id`, a partner that enrolled them.
  """
  @type filter :: %{optional(:email) => String.t(), optional(:partner_id) => Ecto.UUID.t()}

  @doc """
  Returns a page of the members the filter keeps, every member with an empty
  one, in the order of creation, each with their enrolments, and their total.
  """
  @callback list_members(Page.t(), filter()) :: Page.result(Member.t())

  @doc "Returns the member with the public id and their enrolments, or `{:error, :not_found}`."
  @callback fetch_member(Ecto.UUID.t()) :: {:ok, Member.t()} | {:error, :not_found}

  @doc "Returns the member with the email, without regard to case, without their enrolments."
  @callback fetch_member_by_email(String.t()) :: {:ok, Member.t()} | {:error, :not_found}

  @doc "Returns the number of enrolments of each given partner that has any."
  @callback count_by_partners([Ecto.UUID.t()]) :: %{Ecto.UUID.t() => pos_integer()}

  @doc "Returns the number of members, each counted once however many partners enrolled them."
  @callback count_members() :: non_neg_integer()
end
