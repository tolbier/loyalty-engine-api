defmodule LoyaltyEngine.Ledger.Ports.Transactions.TransactionLister do
  @moduledoc """
  Outbound port that lists the transactions of a wallet, one page at a time:
  those with an entry in one of the wallet's member accounts, newest first,
  loaded as `TransactionFetcher` loads them.
  """

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Lists a page of the transactions of the wallet with the given public id, and
  their total, or returns `{:error, :not_found}` for an unknown wallet.
  """
  @callback list_by_wallet(Ecto.UUID.t(), Ecto.UUID.t(), Page.t()) ::
              {:ok, Page.result(Transaction.t())} | {:error, :not_found}
end
