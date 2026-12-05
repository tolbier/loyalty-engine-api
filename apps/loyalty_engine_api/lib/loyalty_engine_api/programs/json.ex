defmodule LoyaltyEngineApi.Programs.JSON do
  @moduledoc """
  Renders programs as JSON:API `programs` resources: a partner's loyalty
  program and the currency of its points, which clients send to earn and
  redeem (D45). The resource `id` is the program's public id.
  """

  use LoyaltyEngineApi, :verified_routes

  alias LoyaltyEngineApi.JsonApi.Pagination

  @typedoc "The program fields that are rendered; other fields are ignored."
  @type program :: %{
          :public_id => String.t(),
          :name => String.t(),
          :currency => String.t(),
          optional(atom()) => term()
        }

  @doc "A document with a page of the partner's programs, its links, and the total."
  @spec index(%{entries: [program()], total: non_neg_integer(), page: Pagination.page()}) ::
          map()
  def index(%{entries: programs, total: total, page: page}) do
    %{
      data: Enum.map(programs, &resource/1),
      links: Pagination.links(~p"/api/v1/programs", page, total),
      meta: Pagination.meta(total)
    }
  end

  @doc "The JSON:API resource of a program."
  @spec resource(program()) :: map()
  def resource(program) do
    %{
      type: "programs",
      id: program.public_id,
      attributes: %{name: program.name, currency: program.currency}
    }
  end
end
