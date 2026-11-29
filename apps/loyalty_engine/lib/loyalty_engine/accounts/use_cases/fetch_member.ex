defmodule LoyaltyEngine.Accounts.UseCases.FetchMember do
  @moduledoc """
  Use case that fetches a member by public id. An id that is not a UUID cannot
  belong to a member, so it is not found without a lookup.
  """

  alias LoyaltyEngine.Accounts.Member
  alias LoyaltyEngine.Accounts.Ports.MemberFetcher
  alias LoyaltyEngine.Infrastructure.Config

  @doc "Fetches the member through the `member_fetcher` configured for `LoyaltyEngine.Accounts`."
  @spec call(term()) :: {:ok, Member.t()} | {:error, :not_found}
  def call(public_id) do
    case Ecto.UUID.cast(public_id) do
      {:ok, uuid} -> member_fetcher().fetch(uuid)
      :error -> {:error, :not_found}
    end
  end

  @spec member_fetcher() :: MemberFetcher.t()
  defp member_fetcher, do: Config.fetch!(LoyaltyEngine.Accounts, :member_fetcher)
end
