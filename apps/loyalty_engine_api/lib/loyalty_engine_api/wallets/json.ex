defmodule LoyaltyEngineApi.Wallets.JSON do
  @moduledoc """
  Renders wallets as JSON:API `wallets` resources (D17), with their `balance`,
  a `member` relationship with only the public id of their member, and
  `links.self`. The resource `id` is the wallet's public id.
  """

  use LoyaltyEngineApi, :verified_routes

  alias LoyaltyEngineApi.JsonApi.Pagination

  @typedoc "The wallet fields that are rendered; other fields are ignored."
  @type wallet :: %{
          :public_id => String.t(),
          :member_id => String.t(),
          :balance => non_neg_integer(),
          optional(atom()) => term()
        }

  @doc "A document with one wallet."
  @spec show(wallet()) :: map()
  def show(wallet), do: %{data: resource(wallet)}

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
      links: Pagination.links(~p"/api/members/#{member_public_id}/wallets", page, total),
      meta: Pagination.meta(total)
    }
  end

  @doc "The JSON:API resource of a wallet, also included in member documents."
  @spec resource(wallet()) :: map()
  def resource(wallet) do
    %{
      type: "wallets",
      id: wallet.public_id,
      attributes: %{balance: wallet.balance},
      relationships: %{member: %{data: %{type: "members", id: wallet.member_id}}},
      links: %{self: ~p"/api/wallets/#{wallet.public_id}"}
    }
  end
end
