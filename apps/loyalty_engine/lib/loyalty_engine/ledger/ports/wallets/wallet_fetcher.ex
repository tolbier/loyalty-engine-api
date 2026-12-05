defmodule LoyaltyEngine.Ledger.Ports.Wallets.WalletFetcher do
  @moduledoc "Outbound port that fetches a wallet by public id."

  alias LoyaltyEngine.Ledger.Wallet

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Returns the wallet with the public id, or `{:error, :not_found}`."
  @callback fetch(Ecto.UUID.t(), Ecto.UUID.t()) :: {:ok, Wallet.t()} | {:error, :not_found}
end
