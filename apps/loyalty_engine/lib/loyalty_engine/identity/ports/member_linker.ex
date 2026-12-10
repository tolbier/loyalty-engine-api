defmodule LoyaltyEngine.Identity.Ports.MemberLinker do
  @moduledoc """
  Outbound port of `LinkMember` (D67): it stores a user's link to a member.
  """

  alias LoyaltyEngine.Identity.User

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Links the user to the member with the public id, unless it already is, and
  returns the user with their links. It joins the caller's transaction.
  """
  @callback link_member(User.t(), member_id :: Ecto.UUID.t()) :: User.t()
end
