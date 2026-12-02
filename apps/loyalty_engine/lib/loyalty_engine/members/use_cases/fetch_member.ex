defmodule LoyaltyEngine.Members.UseCases.FetchMember do
  @moduledoc """
  Use case that fetches a member by public id. An id that is not a UUID cannot
  belong to a member, so it is not found without a lookup.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.PublicId
  alias LoyaltyEngine.Members.Member
  alias LoyaltyEngine.Members.Ports.MemberFetcher

  @doc "Fetches the member through the `member_store` configured for `LoyaltyEngine.Members`."
  @spec call(term()) :: {:ok, Member.t()} | {:error, :not_found}
  def call(public_id) do
    with {:ok, uuid} <- PublicId.cast(public_id), do: member_store().fetch(uuid)
  end

  @spec member_store() :: MemberFetcher.t()
  defp member_store, do: Config.fetch!(LoyaltyEngine.Members, :member_store)
end
