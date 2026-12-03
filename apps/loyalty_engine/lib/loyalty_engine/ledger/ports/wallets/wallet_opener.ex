defmodule LoyaltyEngine.Ledger.Ports.Wallets.WalletOpener do
  @moduledoc """
  Outbound port that opens wallets.

  `open/1` joins the caller's transaction when there is one, so a caller can
  create a member and their wallet atomically.
  """

  alias LoyaltyEngine.Ledger.Wallet

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Opens the wallet of a member. Returns `{:error, :wallet_exists}` when the
  member already has one.
  """
  @callback open(Wallet.member_id()) :: {:ok, Wallet.t()} | {:error, :wallet_exists}
end
