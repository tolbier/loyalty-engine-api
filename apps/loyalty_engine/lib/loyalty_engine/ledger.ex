defmodule LoyaltyEngine.Ledger do
  @moduledoc """
  Public facade of the ledger context, which owns the members' wallets and
  their points movements.
  """

  # Ledger depends on no other context.
  use Boundary, deps: [LoyaltyEngine.Infrastructure], exports: [Discrepancy, Wallet]

  alias LoyaltyEngine.Ledger.Discrepancy
  alias LoyaltyEngine.Ledger.MovementRequest
  alias LoyaltyEngine.Ledger.Transaction
  alias LoyaltyEngine.Ledger.UseCases.Movements.EarnPoints
  alias LoyaltyEngine.Ledger.UseCases.Movements.RedeemPoints
  alias LoyaltyEngine.Ledger.UseCases.Movements.ReverseTransaction
  alias LoyaltyEngine.Ledger.UseCases.Reconciliation.ReconcileLedger
  alias LoyaltyEngine.Ledger.UseCases.Transactions.FetchTransaction
  alias LoyaltyEngine.Ledger.UseCases.Transactions.ListTransactions
  alias LoyaltyEngine.Ledger.UseCases.Wallets.FetchWallet
  alias LoyaltyEngine.Ledger.UseCases.Wallets.ListWallets
  alias LoyaltyEngine.Ledger.UseCases.Wallets.ListWalletsByMembers
  alias LoyaltyEngine.Ledger.UseCases.Wallets.OpenWallet
  alias LoyaltyEngine.Ledger.Wallet

  @typedoc "The transactions of a page, their total number, the page, and the wallet."
  @type transaction_listing :: ListTransactions.listing()

  @typedoc "The wallets of a page, their total number, and the page."
  @type wallet_listing :: ListWallets.listing()

  @doc """
  Opens the wallet of the member with the given public id. It joins the
  caller's transaction when there is one.
  """
  @spec open_wallet(Wallet.member_id()) :: {:ok, Wallet.t()} | {:error, :wallet_exists}
  defdelegate open_wallet(member_id), to: OpenWallet, as: :call

  @doc """
  Earns points for a wallet in the program of the given currency, with the
  attributes `:wallet_id`, `:currency`, `:amount`, `:idempotency_key`, and an
  optional `:external_reference`. It records the transaction, its entries,
  and the balance together, or nothing. A retry with the same key and request
  returns the original transaction and earns nothing (D28).
  """
  @spec earn_points(term()) :: {:ok, Transaction.t()} | {:error, EarnPoints.error()}
  defdelegate earn_points(attrs), to: EarnPoints, as: :call

  @doc """
  Redeems points of a wallet in the program of the given currency, with the
  same attributes as `earn_points/1`. It records the transaction, its entries,
  and the debit together, or nothing; it returns
  `{:error, :insufficient_balance}` when the balance does not cover the amount,
  and never makes it negative. A retry with the same key and request returns
  the original transaction and redeems nothing (D28).
  """
  @spec redeem_points(term()) :: {:ok, Transaction.t()} | {:error, RedeemPoints.error()}
  defdelegate redeem_points(attrs), to: RedeemPoints, as: :call

  @doc """
  Reverses an earn or a redemption with a compensating transaction, with the
  attributes `:transaction_id`, the public id of the original, `:reason`, the
  code of a reversal reason, `:idempotency_key`, and an optional
  `:external_reference`. The original is never changed, and a transaction is
  reversed at most once. Reversing an earn whose points were already spent
  returns `{:error, :insufficient_balance}`.
  """
  @spec reverse_transaction(term()) ::
          {:ok, Transaction.t()} | {:error, ReverseTransaction.error()}
  defdelegate reverse_transaction(attrs), to: ReverseTransaction, as: :call

  @doc """
  Reconciles the whole ledger: checks that the entries of every transaction
  sum to zero per currency, and that every member balance equals the sum of
  its entries. It returns the discrepancies found, `[]` when the ledger
  reconciles, and never corrects anything (D34).
  """
  @spec reconcile() :: {:ok, [Discrepancy.t()]}
  defdelegate reconcile(), to: ReconcileLedger, as: :call

  @doc """
  Fetches a transaction by public id, with its entries and their accounts, or
  returns `{:error, :not_found}`. The balances of the accounts are the current
  ones.
  """
  @spec fetch_transaction(term()) :: {:ok, Transaction.t()} | {:error, :not_found}
  defdelegate fetch_transaction(public_id), to: FetchTransaction, as: :call

  @doc """
  Lists the transaction history of the wallet with the given public id, newest
  first, one page at a time, each transaction loaded as in
  `fetch_transaction/1`. The page has optional `:number` and `:size` values
  (D18); invalid ones return `{:error, :invalid_page}`. An unknown wallet, or
  an id that is not a UUID, returns `{:error, :not_found}`.
  """
  @spec list_transactions(term(), term()) ::
          {:ok, transaction_listing()} | {:error, :invalid_page | :not_found}
  defdelegate list_transactions(wallet_id, page_attrs), to: ListTransactions, as: :call

  @doc "The largest amount of one earn or redemption (step 6.16)."
  @spec max_amount() :: pos_integer()
  defdelegate max_amount(), to: MovementRequest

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
  @spec list_wallets_by_members([Wallet.member_id()]) ::
          ListWalletsByMembers.wallets_by_member()
  defdelegate list_wallets_by_members(member_ids), to: ListWalletsByMembers, as: :call
end
