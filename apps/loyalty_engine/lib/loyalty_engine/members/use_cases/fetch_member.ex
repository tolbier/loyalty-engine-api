defmodule LoyaltyEngine.Members.UseCases.FetchMember do
  @moduledoc """
  Use case that fetches a member a partner enrolled, or several, by the
  members' public ids, or one by the partner's customer reference. An id that is not a UUID cannot belong to a member, so
  it is not found without a lookup.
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

  @doc "Fetches the partner's enrolment with the customer reference, trimmed."
  @spec by_reference(term(), term()) :: {:ok, Enrolment.t()} | {:error, :not_found}
  def by_reference(partner_id, reference) when is_binary(reference) do
    with {:ok, partner_uuid} <- PublicId.cast(partner_id),
         do: member_directory().fetch_enrolment_by_reference(partner_uuid, String.trim(reference))
  end

  def by_reference(_partner_id, _reference), do: {:error, :not_found}

  @doc """
  Lists the partner's enrolments of the members with the public ids through
  the `member_directory`; ids that are not UUIDs cannot belong to a member and
  are skipped.
  """
  @spec many(term(), [term()]) :: [Enrolment.t()]
  def many(partner_id, member_ids) do
    uuids = for id <- member_ids, {:ok, uuid} <- [PublicId.cast(id)], do: uuid

    case PublicId.cast(partner_id) do
      {:ok, partner_uuid} when uuids != [] ->
        member_directory().list_enrolments_of(partner_uuid, uuids)

      _other ->
        []
    end
  end

  @spec member_directory() :: MemberDirectory.t()
  defp member_directory, do: Config.fetch!(LoyaltyEngine.Members, :member_directory)
end
