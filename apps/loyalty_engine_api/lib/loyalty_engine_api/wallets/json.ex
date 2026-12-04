defmodule LoyaltyEngineApi.Wallets.JSON do
  @moduledoc """
  Renders wallets as JSON:API `wallets` resources (D17), with a `member`
  relationship with only the public id of their member, an `accounts`
  relationship with their balances, one per program (D24), and `links.self`.
  Documents include the accounts. The resource `id` is the wallet's public id.
  """

  use LoyaltyEngineApi, :verified_routes

  alias LoyaltyEngineApi.Accounts
  alias LoyaltyEngineApi.JsonApi.Pagination

  @typedoc "The wallet fields that are rendered; other fields are ignored."
  @type wallet :: %{
          :public_id => String.t(),
          :member_id => String.t(),
          :accounts => [Accounts.JSON.account()],
          optional(atom()) => term()
        }

  @doc "A document with one wallet."
  @spec show(wallet()) :: map()
  def show(wallet), do: %{data: resource(wallet), included: included([wallet])}

  @doc "A document with a page of a member's wallets, its links, and the total."
  @spec index(%{
          entries: [wallet()],
          total: non_neg_integer(),
          page: Pagination.page(),
          member_id: String.t()
        }) :: map()
  def index(%{entries: wallets, total: total, page: page, member_id: member_public_id}) do
    %{
      data: Enum.map(wallets, &resource/1),
      included: included(wallets),
      links: Pagination.links(~p"/api/v1/members/#{member_public_id}/wallets", page, total),
      meta: Pagination.meta(total)
    }
  end

  @doc "The JSON:API resource of a wallet, also included in member documents."
  @spec resource(wallet()) :: map()
  def resource(wallet) do
    %{
      type: "wallets",
      id: wallet.public_id,
      relationships: %{
        member: %{data: %{type: "members", id: wallet.member_id}},
        accounts: %{data: Enum.map(wallet.accounts, &Accounts.JSON.identifier/1)}
      },
      links: %{self: ~p"/api/v1/wallets/#{wallet.public_id}"}
    }
  end

  @doc "The account resources of some wallets, to include in a document."
  @spec included([wallet()]) :: [map()]
  def included(wallets) do
    for wallet <- wallets,
        account <- wallet.accounts,
        do: Accounts.JSON.resource(account, wallet.public_id)
  end
end
