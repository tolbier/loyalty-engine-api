defmodule LoyaltyEngine.Loyalty do
  @moduledoc """
  Public facade of the loyalty context, which owns the members' wallets and,
  from section 6, their points movements.
  """

  # Loyalty depends on no other context.
  use Boundary, deps: [LoyaltyEngine.Infrastructure], exports: [Wallet]

  alias LoyaltyEngine.Loyalty.Ports.WalletOpener
  alias LoyaltyEngine.Loyalty.UseCases.FetchWallet
  alias LoyaltyEngine.Loyalty.UseCases.ListWallets
  alias LoyaltyEngine.Loyalty.UseCases.ListWalletsByMembers
  alias LoyaltyEngine.Loyalty.UseCases.OpenWallet
  alias LoyaltyEngine.Loyalty.Wallet

  @typedoc "The wallets of a page, their total number, and the page."
  @type wallet_listing :: ListWallets.listing()

  @doc """
  Opens the wallet of the member with the given public id. It joins the
  caller's transaction when there is one.
  """
  @spec open_wallet(WalletOpener.member_id()) :: {:ok, Wallet.t()} | {:error, :wallet_exists}
  defdelegate open_wallet(member_id), to: OpenWallet, as: :call

  @doc "Fetches a wallet by public id, or returns `{:error, :not_found}`."
  @spec fetch_wallet(term()) :: {:ok, Wallet.t()} | {:error, :not_found}
  defdelegate fetch_wallet(public_id), to: FetchWallet, as: :call

  @doc """
  Lists the wallets of the member with the given public id, one page at a
  time. The page has optional `:number` and `:size` values (D18); invalid ones
  return `{:error, :invalid_page}`. An id that is not a UUID returns
  `{:error, :not_found}`; an unknown member has no wallets.
  """
  @spec list_wallets(term(), term()) ::
          {:ok, wallet_listing()} | {:error, :invalid_page | :not_found}
  defdelegate list_wallets(member_id, page_attrs), to: ListWallets, as: :call

  @doc """
  Returns the wallets of each of the members with the given public ids, with
  one lookup. A member without wallets maps to `[]`.
  """
  @spec list_wallets_by_members([WalletOpener.member_id()]) ::
          ListWalletsByMembers.wallets_by_member()
  defdelegate list_wallets_by_members(member_ids), to: ListWalletsByMembers, as: :call
end
