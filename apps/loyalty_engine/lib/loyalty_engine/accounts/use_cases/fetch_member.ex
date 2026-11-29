defmodule LoyaltyEngine.Accounts.UseCases.FetchMember do
  @moduledoc """
  Use case that fetches a member by public id. An id that is not a UUID cannot
  belong to a member, so it is not found without a lookup.
  """

  alias LoyaltyEngine.Accounts.Member
  alias LoyaltyEngine.Accounts.Ports.MemberFetcher
  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.PublicId

  @doc "Fetches the member through the `member_store` configured for `LoyaltyEngine.Accounts`."
  @spec call(term()) :: {:ok, Member.t()} | {:error, :not_found}
  def call(public_id) do
    with {:ok, uuid} <- PublicId.cast(public_id), do: member_store().fetch(uuid)
  end

  @spec member_store() :: MemberFetcher.t()
  defp member_store, do: Config.fetch!(LoyaltyEngine.Accounts, :member_store)
end
