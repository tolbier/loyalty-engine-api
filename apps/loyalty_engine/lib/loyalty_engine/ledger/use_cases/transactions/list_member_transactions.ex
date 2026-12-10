defmodule LoyaltyEngine.Ledger.UseCases.Transactions.ListMemberTransactions do
  @moduledoc """
  Use case that lists the transactions of members in every program, newest
  first and one page at a time, for the members themselves (D67), each as the
  movement of their points.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Ledger.MemberMovement
  alias LoyaltyEngine.Ledger.Ports.TransactionHistory
  alias LoyaltyEngine.Ledger.Wallet

  @typedoc "The movements of a page, their total number, and the page."
  @type listing :: %{entries: [MemberMovement.t()], total: non_neg_integer(), page: Page.t()}

  @doc """
  Validates the page with `Page.new/1` and lists it through the
  `transaction_history` configured for `LoyaltyEngine.Ledger`.
  """
  @spec call([Wallet.member_id()], term()) :: {:ok, listing()} | {:error, :invalid_page}
  def call(member_ids, page_attrs) do
    with {:ok, page} <- Page.new(page_attrs),
         {:ok, listing} <- transaction_history().list_member_transactions(member_ids, page) do
      movements = Enum.map(listing.entries, &MemberMovement.new(&1, member_ids))
      {:ok, %{entries: movements, total: listing.total, page: page}}
    end
  end

  @spec transaction_history() :: TransactionHistory.t()
  defp transaction_history, do: Config.fetch!(LoyaltyEngine.Ledger, :transaction_history)
end
