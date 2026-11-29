defmodule LoyaltyEngine.Accounts.UseCases.FetchMemberWallet do
  @moduledoc """
  Use case that fetches the wallet of a member by the member's public id. It
  fetches the member from `Accounts` and then asks `Loyalty` for the wallet of
  the member's internal id, which never leaves the domain.
  """

  alias LoyaltyEngine.Accounts.UseCases.FetchMember
  alias LoyaltyEngine.Loyalty
  alias LoyaltyEngine.Loyalty.Wallet

  @doc "Fetches the wallet, or returns `{:error, :not_found}` for an unknown member."
  @spec call(term()) :: {:ok, Wallet.t()} | {:error, :not_found}
  def call(member_public_id) do
    with {:ok, member} <- FetchMember.call(member_public_id) do
      Loyalty.fetch_wallet(member.id)
    end
  end
end
