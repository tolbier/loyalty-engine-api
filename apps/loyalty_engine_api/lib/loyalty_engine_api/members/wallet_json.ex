defmodule LoyaltyEngineApi.Members.WalletJSON do
  @moduledoc """
  Renders a member's wallet as a JSON:API `wallets` resource (D17), with its
  `balance` and a `member` relationship to the member's public id.
  """

  use LoyaltyEngineApi, :verified_routes

  @typedoc "The wallet fields that are rendered; other fields are ignored."
  @type wallet :: %{
          :public_id => String.t(),
          :balance => non_neg_integer(),
          optional(atom()) => term()
        }

  @doc "A document with the wallet of the member with the public id."
  @spec show(wallet(), String.t()) :: map()
  def show(wallet, member_public_id) do
    %{
      data: %{
        type: "wallets",
        id: wallet.public_id,
        attributes: %{balance: wallet.balance},
        relationships: %{
          member: %{
            data: %{type: "members", id: member_public_id},
            links: %{related: ~p"/api/members/#{member_public_id}"}
          }
        },
        links: %{self: ~p"/api/members/#{member_public_id}/wallet"}
      }
    }
  end
end
