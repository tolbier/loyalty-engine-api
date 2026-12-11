defmodule LoyaltyEngine.Identity.UseCases.LinkMember do
  @moduledoc """
  Use case that links a user to the member enrolled with an email, if any
  (D67), which gives them the member role. `SignIn` and `VerifyEmail` call it
  within their own transaction, once the user has proved they control the
  email.
  """

  alias LoyaltyEngine.Identity.Ports.MemberLinker
  alias LoyaltyEngine.Identity.Ports.MemberLookup
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Infrastructure.Config

  @doc """
  Links the user, whose links must be loaded, to the member with the email,
  and returns the user with their links. A user without a member to link, or
  already linked to it, is returned as is.
  """
  @spec call(User.t(), String.t()) :: User.t()
  def call(%User{} = user, email) do
    case member_lookup().fetch_member_by_email(email) do
      {:ok, member} -> link(user, member.id)
      {:error, :not_found} -> user
    end
  end

  defp link(user, member_id) do
    if linked?(user, member_id),
      do: user,
      else: member_linker().link_member(user, member_id)
  end

  defp linked?(user, member_id), do: Enum.any?(user.user_members, &(&1.member_id == member_id))

  @spec member_linker() :: MemberLinker.t()
  defp member_linker, do: Config.fetch!(LoyaltyEngine.Identity, :member_linker)

  @spec member_lookup() :: MemberLookup.t()
  defp member_lookup, do: Config.fetch!(LoyaltyEngine.Identity, :member_lookup)
end
