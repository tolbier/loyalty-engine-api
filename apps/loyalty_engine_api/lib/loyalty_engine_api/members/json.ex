defmodule LoyaltyEngineApi.Members.JSON do
  @moduledoc """
  Renders members as JSON:API `members` resources (D17). The resource `id` is
  the member's public id; the internal id is never rendered. The `wallets`
  relationship has the identifiers of the member's wallets and a `related` link
  to their collection, and the wallets themselves, with their
  `/api/wallets/:id` link and their accounts, are in the top-level `included`
  array.
  """

  use LoyaltyEngineApi, :verified_routes

  alias LoyaltyEngineApi.JsonApi.Pagination
  alias LoyaltyEngineApi.Wallets

  @typedoc "The member fields that are rendered; other fields are ignored."
  @type member :: %{
          :public_id => String.t(),
          :name => String.t(),
          :email => String.t(),
          optional(atom()) => term()
        }

  @typedoc "The wallets of each member, by member public id."
  @type wallets_by_member :: %{String.t() => [Wallets.JSON.wallet()]}

  @doc "A document with one member, including their wallets."
  @spec show(member(), [Wallets.JSON.wallet()]) :: map()
  def show(member, wallets) do
    %{data: resource(member, wallets), included: included(wallets)}
  end

  @doc """
  A document with a page of members, including their wallets, its pagination
  links, and the total.
  """
  @spec index(
          %{entries: [member()], total: non_neg_integer(), page: Pagination.page()},
          wallets_by_member()
        ) :: map()
  def index(%{entries: members, total: total, page: page}, wallets_by_member) do
    wallets = &Map.get(wallets_by_member, &1.public_id, [])

    %{
      data: Enum.map(members, &resource(&1, wallets.(&1))),
      included: included(Enum.flat_map(members, wallets)),
      links: Pagination.links(~p"/api/v1/members", page, total),
      meta: Pagination.meta(total)
    }
  end

  @doc "The path of a member."
  @spec path(String.t()) :: String.t()
  def path(public_id), do: ~p"/api/v1/members/#{public_id}"

  defp included(wallets),
    do: Enum.map(wallets, &Wallets.JSON.resource/1) ++ Wallets.JSON.included(wallets)

  defp resource(member, wallets) do
    %{
      type: "members",
      id: member.public_id,
      attributes: %{name: member.name, email: member.email},
      relationships: %{
        wallets: %{
          data: Enum.map(wallets, &%{type: "wallets", id: &1.public_id}),
          links: %{related: ~p"/api/v1/members/#{member.public_id}/wallets"}
        }
      },
      links: %{self: path(member.public_id)}
    }
  end
end
