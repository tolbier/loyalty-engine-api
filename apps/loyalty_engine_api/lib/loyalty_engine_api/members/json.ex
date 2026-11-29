defmodule LoyaltyEngineApi.Members.JSON do
  @moduledoc """
  Renders members as JSON:API `members` resources (D17). The resource `id` is
  the member's public id; the internal id is never rendered. The `wallet`
  relationship has only a `related` link, so listing members reads no wallets.
  """

  use LoyaltyEngineApi, :verified_routes

  alias LoyaltyEngineApi.JsonApi.Pagination

  @typedoc "The member fields that are rendered; other fields are ignored."
  @type member :: %{
          :public_id => String.t(),
          :name => String.t(),
          :email => String.t(),
          optional(atom()) => term()
        }

  @doc "A document with one member."
  @spec show(member()) :: map()
  def show(member), do: %{data: resource(member)}

  @doc "A document with a page of members, its pagination links, and the total."
  @spec index(%{entries: [member()], total: non_neg_integer(), page: Pagination.page()}) ::
          map()
  def index(%{entries: members, total: total, page: page}) do
    %{
      data: Enum.map(members, &resource/1),
      links: Pagination.links(~p"/api/members", page, total),
      meta: Pagination.meta(total)
    }
  end

  @doc "The path of a member."
  @spec path(String.t()) :: String.t()
  def path(public_id), do: ~p"/api/members/#{public_id}"

  defp resource(member) do
    %{
      type: "members",
      id: member.public_id,
      attributes: %{name: member.name, email: member.email},
      relationships: %{
        wallet: %{links: %{related: ~p"/api/members/#{member.public_id}/wallet"}}
      },
      links: %{self: path(member.public_id)}
    }
  end
end
