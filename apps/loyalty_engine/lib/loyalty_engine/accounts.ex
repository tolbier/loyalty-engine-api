defmodule LoyaltyEngine.Accounts do
  @moduledoc """
  Public facade of the accounts context, which owns the members. Registering a
  member also opens their wallet in the `Loyalty` context.
  """

  # Accounts opens wallets through the Loyalty facade; Loyalty never calls back.
  use Boundary, deps: [LoyaltyEngine.Infrastructure, LoyaltyEngine.Loyalty], exports: [Member]

  alias LoyaltyEngine.Accounts.Member
  alias LoyaltyEngine.Accounts.UseCases.FetchMember
  alias LoyaltyEngine.Accounts.UseCases.FetchMemberWallet
  alias LoyaltyEngine.Accounts.UseCases.ListMembers
  alias LoyaltyEngine.Accounts.UseCases.RegisterMember
  alias LoyaltyEngine.Loyalty.Wallet

  @doc """
  Registers a member with their wallet.

  Returns `{:error, {:invalid, errors}}` with one error code per invalid field,
  or `{:error, :email_taken}` when the email is already used.
  """
  @spec register(term()) :: {:ok, RegisterMember.registered()} | {:error, RegisterMember.error()}
  defdelegate register(attrs), to: RegisterMember, as: :call

  @doc """
  Lists members one page at a time, in a stable order by insertion. The page
  has optional `:number` and `:size` values (D18); invalid ones return
  `{:error, :invalid_page}`.
  """
  @spec list_members(term()) :: {:ok, ListMembers.listing()} | {:error, :invalid_page}
  defdelegate list_members(page_attrs), to: ListMembers, as: :call

  @doc "Fetches a member by public id, or returns `{:error, :not_found}`."
  @spec fetch_member(term()) :: {:ok, Member.t()} | {:error, :not_found}
  defdelegate fetch_member(public_id), to: FetchMember, as: :call

  @doc """
  Fetches the wallet of a member by the member's public id, or returns
  `{:error, :not_found}` for an unknown member.
  """
  @spec fetch_member_wallet(term()) :: {:ok, Wallet.t()} | {:error, :not_found}
  defdelegate fetch_member_wallet(member_public_id), to: FetchMemberWallet, as: :call
end
