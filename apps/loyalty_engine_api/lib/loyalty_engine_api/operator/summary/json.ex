defmodule LoyaltyEngineApi.Operator.Summary.JSON do
  @moduledoc """
  Renders the platform's summary (D53) as one JSON:API `platformSummaries`
  resource, whose id is always `platform`.
  """

  use LoyaltyEngineApi, :verified_routes

  alias LoyaltyEngineApi.Activity

  @typedoc "The totals of a program, with the partner that owns it."
  @type program_totals :: %{
          :partner => %{:public_id => String.t(), :name => String.t(), optional(atom()) => term()},
          optional(atom()) => term()
        }

  @typedoc "The platform's summary."
  @type summary :: %{
          partner_count: non_neg_integer(),
          member_count: non_neg_integer(),
          programs: [program_totals()]
        }

  @doc "A document with the platform's summary."
  @spec show(summary()) :: map()
  def show(summary) do
    %{
      data: %{
        type: "platformSummaries",
        id: "platform",
        attributes: %{
          partnerCount: summary.partner_count,
          memberCount: summary.member_count,
          programs: Enum.map(summary.programs, &program/1)
        },
        links: %{self: ~p"/api/v1/operator/summary"}
      }
    }
  end

  defp program(totals) do
    totals
    |> Activity.JSON.program()
    |> Map.merge(%{partnerId: totals.partner.public_id, partnerName: totals.partner.name})
  end
end
