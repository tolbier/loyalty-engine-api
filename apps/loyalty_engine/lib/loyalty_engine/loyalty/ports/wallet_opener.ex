defmodule LoyaltyEngine.Loyalty.Ports.WalletOpener do
  @moduledoc """
  Outbound port that opens wallets.

  `open/1` joins the caller's transaction when there is one, so a caller can
  create a member and their wallet atomically.
  """

  alias LoyaltyEngine.Loyalty.Wallet

  @typedoc "A module that implements this port."
  @type t :: module()

  @typedoc "The internal id of the member who owns the wallet."
  @type member_id :: pos_integer()

  @doc """
  Opens the wallet of a member. Returns `{:error, :wallet_exists}` when the
  member already has one.
  """
  @callback open(member_id()) :: {:ok, Wallet.t()} | {:error, :wallet_exists}
end
