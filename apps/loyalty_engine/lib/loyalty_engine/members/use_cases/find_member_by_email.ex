defmodule LoyaltyEngine.Members.UseCases.FindMemberByEmail do
  @moduledoc """
  Use case that finds the member of an email, without regard to case, so the
  member can sign in (D67).
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Members.Member
  alias LoyaltyEngine.Members.Ports.MemberCatalog

  @doc "The member with the email, without their enrolments."
  @spec call(String.t()) :: {:ok, Member.t()} | {:error, :not_found}
  def call(email) when is_binary(email), do: member_catalog().fetch_member_by_email(email)

  @spec member_catalog() :: MemberCatalog.t()
  defp member_catalog, do: Config.fetch!(LoyaltyEngine.Members, :member_catalog)
end
