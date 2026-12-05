defmodule LoyaltyEngineApi.Operator.Partners.JSON do
  @moduledoc """
  Renders partners for the operator (D49) as JSON:API `partners` resources:
  the name and the number of members the partner enrolled, with the partner's
  programs as included `programs` resources.
  """

  use LoyaltyEngineApi, :verified_routes

  alias LoyaltyEngineApi.JsonApi.Pagination
  alias LoyaltyEngineApi.Programs

  @typedoc "The partner fields that are rendered; other fields are ignored."
  @type partner :: %{:public_id => String.t(), :name => String.t(), optional(atom()) => term()}

  @typedoc "What the view adds to each partner, by its public id."
  @type details :: %{
          programs: %{String.t() => [Programs.JSON.program()]},
          member_counts: %{String.t() => non_neg_integer()}
        }

  @doc "A document with a page of partners, their programs included, and pagination."
  @spec index(
          %{entries: [partner()], total: non_neg_integer(), page: Pagination.page()},
          details()
        ) ::
          map()
  def index(%{entries: partners, total: total, page: page}, details) do
    %{
      data: Enum.map(partners, &resource(&1, details)),
      included:
        Enum.flat_map(partners, &programs(&1, details)) |> Enum.map(&Programs.JSON.resource/1),
      links: Pagination.links(~p"/api/v1/operator/partners", page, total),
      meta: Pagination.meta(total)
    }
  end

  @doc "A document with one partner and its programs."
  @spec show(partner(), details()) :: map()
  def show(partner, details) do
    %{
      data: resource(partner, details),
      included: partner |> programs(details) |> Enum.map(&Programs.JSON.resource/1)
    }
  end

  defp programs(partner, details), do: Map.get(details.programs, partner.public_id, [])

  defp resource(partner, details) do
    %{
      type: "partners",
      id: partner.public_id,
      attributes: %{
        name: partner.name,
        memberCount: Map.get(details.member_counts, partner.public_id, 0)
      },
      relationships: %{
        programs: %{
          data: Enum.map(programs(partner, details), &%{type: "programs", id: &1.public_id})
        }
      },
      links: %{self: ~p"/api/v1/operator/partners/#{partner.public_id}"}
    }
  end
end
