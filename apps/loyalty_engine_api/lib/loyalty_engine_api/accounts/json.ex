defmodule LoyaltyEngineApi.Accounts.JSON do
  @moduledoc """
  Renders member accounts as JSON:API `accounts` resources (D24): the balance
  of a wallet in one program's currency, with a `wallet` relationship. They are
  included in wallet and transaction documents, and have no endpoint of their
  own yet.
  """

  @typedoc "The account fields that are rendered, with its program loaded."
  @type account :: %{
          :public_id => String.t(),
          :balance => non_neg_integer(),
          :program => %{:currency => String.t(), optional(atom()) => term()},
          optional(atom()) => term()
        }

  @doc "The resource identifier of an account."
  @spec identifier(account()) :: map()
  def identifier(account), do: %{type: "accounts", id: account.public_id}

  @doc "The JSON:API resource of an account of the wallet with the given public id."
  @spec resource(account(), String.t()) :: map()
  def resource(account, wallet_public_id) do
    %{
      type: "accounts",
      id: account.public_id,
      attributes: %{currency: account.program.currency, balance: account.balance},
      relationships: %{wallet: %{data: %{type: "wallets", id: wallet_public_id}}}
    }
  end
end
