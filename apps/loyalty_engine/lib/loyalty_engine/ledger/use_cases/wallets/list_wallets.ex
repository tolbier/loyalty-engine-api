defmodule LoyaltyEngine.Ledger.UseCases.Wallets.ListWallets do
  @moduledoc """
  Use case that lists the wallets of a member, identified by public id, one
  page at a time. An id that is not a UUID cannot belong to a member, so it is
  not found without a lookup.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Infrastructure.PublicId
  alias LoyaltyEngine.Ledger.Ports.WalletDirectory
  alias LoyaltyEngine.Ledger.Wallet

  @typedoc """
  The wallets of a page, their total number, the page, and the member's public
  id as stored, in lowercase.
  """
  @type listing :: %{
          entries: [Wallet.t()],
          total: non_neg_integer(),
          page: Page.t(),
          member_id: Wallet.member_id()
        }

  @doc """
  Validates the page with `Page.new/1` and lists it through the `wallet_directory`
  configured for `LoyaltyEngine.Ledger`.
  """
  @spec call(Ecto.UUID.t(), term(), term()) ::
          {:ok, listing()} | {:error, :invalid_page | :not_found}
  def call(partner_id, member_id, page_attrs) do
    with {:ok, member_id} <- PublicId.cast(member_id),
         {:ok, page} <- Page.new(page_attrs) do
      listing = wallet_directory().list_wallets_by_member(partner_id, member_id, page)
      {:ok, Map.merge(listing, %{page: page, member_id: member_id})}
    end
  end

  @spec wallet_directory() :: WalletDirectory.t()
  defp wallet_directory, do: Config.fetch!(LoyaltyEngine.Ledger, :wallet_directory)
end
