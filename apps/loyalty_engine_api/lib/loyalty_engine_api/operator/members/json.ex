defmodule LoyaltyEngineApi.Operator.Members.JSON do
  @moduledoc """
  Renders members for the operator (D49) as JSON:API `members` resources: the
  member's email and every enrolment, with the partner's id and name, the
  customer reference, and the name the partner gave. The `wallets`
  relationship has the member's wallets, included with the accounts of every
  partner's programs.
  """

  use LoyaltyEngineApi, :verified_routes

  alias LoyaltyEngineApi.JsonApi.Pagination
  alias LoyaltyEngineApi.Wallets

  @typedoc "The enrolment fields that are rendered."
  @type enrolment :: %{
          :partner_id => String.t(),
          :customer_reference => String.t(),
          :name => String.t(),
          optional(atom()) => term()
        }

  @typedoc "The member fields that are rendered; other fields are ignored."
  @type member :: %{
          :public_id => String.t(),
          :email => String.t(),
          :enrolments => [enrolment()],
          optional(atom()) => term()
        }

  @typedoc "What the view adds to members: their wallets and the names of partners."
  @type details :: %{
          wallets: %{String.t() => [Wallets.JSON.wallet()]},
          partner_names: %{String.t() => String.t()}
        }

  @doc """
  A document with a page of members, their wallets and accounts included, and
  pagination links that keep the filter (D54).
  """
  @spec index(
          %{entries: [member()], total: non_neg_integer(), page: Pagination.page()},
          details(),
          %{atom() => String.t()}
        ) ::
          map()
  def index(%{entries: members, total: total, page: page}, details, filter \\ %{}) do
    %{
      data: Enum.map(members, &resource(&1, details)),
      included: members |> Enum.flat_map(&wallets(&1, details)) |> included(),
      links: Pagination.links(~p"/api/v1/operator/members", page, total, filter),
      meta: Pagination.meta(total)
    }
  end

  @doc "A document with one member, their wallets, and accounts."
  @spec show(member(), details()) :: map()
  def show(member, details),
    do: %{data: resource(member, details), included: member |> wallets(details) |> included()}

  defp wallets(member, details), do: Map.get(details.wallets, member.public_id, [])

  defp included(wallets),
    do: Enum.map(wallets, &Wallets.JSON.resource/1) ++ Wallets.JSON.included(wallets)

  defp resource(member, details) do
    %{
      type: "members",
      id: member.public_id,
      attributes: %{
        email: member.email,
        enrolments: Enum.map(member.enrolments, &enrolment(&1, details))
      },
      relationships: %{
        wallets: %{
          data: Enum.map(wallets(member, details), &%{type: "wallets", id: &1.public_id})
        }
      },
      links: %{self: ~p"/api/v1/operator/members/#{member.public_id}"}
    }
  end

  defp enrolment(enrolment, details) do
    %{
      partnerId: enrolment.partner_id,
      partnerName: Map.get(details.partner_names, enrolment.partner_id),
      customerReference: enrolment.customer_reference,
      name: enrolment.name
    }
  end
end
