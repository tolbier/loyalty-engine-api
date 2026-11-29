defmodule LoyaltyEngineApi.JsonApi.Pagination do
  @moduledoc """
  Builds the pagination `links` and `meta` of a collection (D18) from the page
  and total that the domain returns.
  """

  @typedoc "A page number and size, as the domain returns them."
  @type page :: %{:number => pos_integer(), :size => pos_integer(), optional(atom()) => term()}

  @doc "Returns the `first`, `prev`, `next`, and `last` links of a page of `path`."
  @spec links(String.t(), page(), non_neg_integer()) :: %{atom() => String.t() | nil}
  def links(path, %{number: number, size: size}, total) do
    last = max(div(total + size - 1, size), 1)

    %{
      first: link(path, 1, size),
      prev: if(number > 1, do: link(path, min(number - 1, last), size)),
      next: if(number < last, do: link(path, number + 1, size)),
      last: link(path, last, size)
    }
  end

  @doc "Returns the collection `meta`, with the total number of entries."
  @spec meta(non_neg_integer()) :: %{total: non_neg_integer()}
  def meta(total), do: %{total: total}

  defp link(path, number, size), do: "#{path}?page[number]=#{number}&page[size]=#{size}"
end
