defmodule LoyaltyEngineApi.Members.JSON do
  @moduledoc """
  Renders a partner's enrolments as JSON:API `members` resources (D17, D46).
  The resource `id` is the member's public id, and its attributes are the
  customer reference and name the partner gave and the member's email.
  Internal ids are never rendered. The `wallets` relationship has the
  identifiers of the member's wallets and a `related` link to their collection,
  and the wallets themselves, with their `/api/wallets/:id` link and their
  accounts, are in the top-level `included` array.
  """

  use LoyaltyEngineApi, :verified_routes

  alias LoyaltyEngineApi.JsonApi.Pagination
  alias LoyaltyEngineApi.Wallets

  @typedoc "The enrolment fields that are rendered; other fields are ignored."
  @type member :: %{
          :member => %{
            :public_id => String.t(),
            :email => String.t(),
            optional(atom()) => term()
          },
          :customer_reference => String.t(),
          :name => String.t(),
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
    wallets = &Map.get(wallets_by_member, &1.member.public_id, [])

    %{
      data: Enum.map(members, &resource(&1, wallets.(&1))),
      included: included(Enum.flat_map(members, wallets)),
      links: Pagination.links(~p"/api/v1/members", page, total),
      meta: Pagination.meta(total)
    }
  end

  @doc """
  The `members` resources of the enrolments, with their wallets and those
  wallets' accounts, for another document to include.
  """
  @spec included_members([member()], wallets_by_member()) :: [map()]
  def included_members(members, wallets_by_member) do
    wallets = &Map.get(wallets_by_member, &1.member.public_id, [])
    Enum.map(members, &resource(&1, wallets.(&1))) ++ included(Enum.flat_map(members, wallets))
  end

  @doc "The path of a member."
  @spec path(String.t()) :: String.t()
  def path(public_id), do: ~p"/api/v1/members/#{public_id}"

  defp included(wallets),
    do: Enum.map(wallets, &Wallets.JSON.resource/1) ++ Wallets.JSON.included(wallets)

  defp resource(member, wallets) do
    member_id = member.member.public_id

    %{
      type: "members",
      id: member_id,
      attributes: %{
        customerReference: member.customer_reference,
        name: member.name,
        email: member.member.email
      },
      relationships: %{
        wallets: %{
          data: Enum.map(wallets, &%{type: "wallets", id: &1.public_id}),
          links: %{related: ~p"/api/v1/members/#{member_id}/wallets"}
        }
      },
      links: %{self: path(member_id)}
    }
  end
end
