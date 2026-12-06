defmodule LoyaltyEngine.Ledger.Ports.WalletDirectory do
  @moduledoc """
  Outbound port of the use cases that read a partner's wallets: one wallet by
  public id, the wallets of one member a page at a time, and those of several
  members at once. A member has one wallet today (D16); the contract does not
  depend on it.
  """

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Ledger.Wallet

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Returns the wallet with the public id, or `{:error, :not_found}`."
  @callback fetch(Ecto.UUID.t(), Ecto.UUID.t()) :: {:ok, Wallet.t()} | {:error, :not_found}

  @doc """
  Returns the wallets of the member with the public id, in a stable order by
  insertion, and their total number.
  """
  @callback list_wallets_by_member(Ecto.UUID.t(), Wallet.member_id(), Page.t()) ::
              Page.result(Wallet.t())

  @doc """
  Returns the wallets of each member, in a stable order by insertion. A member
  without wallets has no key.
  """
  @callback list_wallets_by_members(Ecto.UUID.t(), [Wallet.member_id()]) ::
              %{Wallet.member_id() => [Wallet.t()]}
end
