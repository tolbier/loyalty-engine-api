defmodule LoyaltyEngine.Ledger.UseCases.Transactions.ListPartnerTransactions do
  @moduledoc """
  Use case that lists every transaction of a partner, newest first and one
  page at a time (step 7.26).
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Ledger.Ports.TransactionHistory
  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "The transactions of a page, their total number, and the page."
  @type listing :: %{entries: [Transaction.t()], total: non_neg_integer(), page: Page.t()}

  @doc """
  Validates the page with `Page.new/1` and lists it through the
  `transaction_history` configured for `LoyaltyEngine.Ledger`.
  """
  @spec call(Ecto.UUID.t(), term()) :: {:ok, listing()} | {:error, :invalid_page}
  def call(partner_id, page_attrs) do
    with {:ok, page} <- Page.new(page_attrs),
         {:ok, listing} <- transaction_history().list_partner_transactions(partner_id, page) do
      {:ok, Map.put(listing, :page, page)}
    end
  end

  @spec transaction_history() :: TransactionHistory.t()
  defp transaction_history, do: Config.fetch!(LoyaltyEngine.Ledger, :transaction_history)
end
