defmodule LoyaltyEngine.Members.UseCases.FetchMember do
  @moduledoc """
  Use case that fetches a member a partner enrolled, by the member's public
  id. An id that is not a UUID cannot belong to a member, so it is not found
  without a lookup.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.PublicId
  alias LoyaltyEngine.Members.Enrolment
  alias LoyaltyEngine.Members.Ports.MemberDirectory

  @doc "Fetches the enrolment through the `member_directory` configured for `LoyaltyEngine.Members`."
  @spec call(term(), term()) :: {:ok, Enrolment.t()} | {:error, :not_found}
  def call(partner_id, member_id) do
    with {:ok, partner_uuid} <- PublicId.cast(partner_id),
         {:ok, member_uuid} <- PublicId.cast(member_id),
         do: member_directory().fetch_enrolment(partner_uuid, member_uuid)
  end

  @spec member_directory() :: MemberDirectory.t()
  defp member_directory, do: Config.fetch!(LoyaltyEngine.Members, :member_directory)
end
