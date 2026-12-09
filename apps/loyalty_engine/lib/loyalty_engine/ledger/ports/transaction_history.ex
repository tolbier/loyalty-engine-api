defmodule LoyaltyEngine.Ledger.Ports.TransactionHistory do
  @moduledoc """
  Outbound port of the use cases that read transactions: a partner's, one by
  public id, and those of a wallet or of the whole partner, and those of
  members in every program (D67), a page at a time, newest first.
  Each comes with the transaction it reverses and its entries, each with its
  account, its program, and its wallet.
  """

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Fetches a transaction, or returns `{:error, :not_found}`."
  @callback fetch_transaction(Ecto.UUID.t(), Ecto.UUID.t()) ::
              {:ok, Transaction.t()} | {:error, :not_found}

  @doc """
  Lists a page of the transactions with an entry in one of the wallet's member
  accounts, and their total, or returns `{:error, :not_found}` for an unknown
  wallet.
  """
  @callback list_transactions(Ecto.UUID.t(), Ecto.UUID.t(), Page.t()) ::
              {:ok, Page.result(Transaction.t())} | {:error, :not_found}

  @doc "Lists a page of the partner's transactions, and their total."
  @callback list_partner_transactions(Ecto.UUID.t(), Page.t()) ::
              {:ok, Page.result(Transaction.t())}

  @doc """
  Lists a page of the transactions with an entry in an account of the
  members' wallets, in any partner's program, and their total.
  """
  @callback list_member_transactions([Ecto.UUID.t()], Page.t()) ::
              {:ok, Page.result(Transaction.t())}
end
