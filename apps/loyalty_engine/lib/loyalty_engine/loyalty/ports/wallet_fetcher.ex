defmodule LoyaltyEngine.Loyalty.Ports.WalletFetcher do
  @moduledoc "Outbound port that fetches the wallet of a member."

  alias LoyaltyEngine.Loyalty.Ports.WalletOpener
  alias LoyaltyEngine.Loyalty.Wallet

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Returns the wallet of the member with the internal id, or
  `{:error, :not_found}`.
  """
  @callback fetch_by_member(WalletOpener.member_id()) ::
              {:ok, Wallet.t()} | {:error, :not_found}
end
