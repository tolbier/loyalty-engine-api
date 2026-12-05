defmodule LoyaltyEngine.Ledger.UseCases.Transactions.ListTransactions do
  @moduledoc """
  Use case that lists the transaction history of a wallet, identified by
  public id, newest first and one page at a time. An id that is not a UUID
  cannot belong to a wallet, so it is not found without a lookup.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Infrastructure.PublicId
  alias LoyaltyEngine.Ledger.Ports.Transactions.TransactionLister
  alias LoyaltyEngine.Ledger.Transaction

  @typedoc """
  The transactions of a page, their total number, the page, and the wallet's
  public id as stored, in lowercase.
  """
  @type listing :: %{
          entries: [Transaction.t()],
          total: non_neg_integer(),
          page: Page.t(),
          wallet_id: Ecto.UUID.t()
        }

  @doc """
  Validates the page with `Page.new/1` and lists it through the `transaction_lister`
  configured for `LoyaltyEngine.Ledger`.
  """
  @spec call(Ecto.UUID.t(), term(), term()) ::
          {:ok, listing()} | {:error, :invalid_page | :not_found}
  def call(partner_id, wallet_id, page_attrs) do
    with {:ok, wallet_id} <- PublicId.cast(wallet_id),
         {:ok, page} <- Page.new(page_attrs),
         {:ok, listing} <- transaction_lister().list_by_wallet(partner_id, wallet_id, page) do
      {:ok, Map.merge(listing, %{page: page, wallet_id: wallet_id})}
    end
  end

  @spec transaction_lister() :: TransactionLister.t()
  defp transaction_lister, do: Config.fetch!(LoyaltyEngine.Ledger, :transaction_lister)
end
