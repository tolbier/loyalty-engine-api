defmodule LoyaltyEngineApi.JsonApi.Pagination do
  @moduledoc """
  Builds the pagination `links` and `meta` of a collection (D18) from the page
  and total that the domain returns.
  """

  @typedoc "A page number and size, as the domain returns them."
  @type page :: %{:number => pos_integer(), :size => pos_integer(), optional(atom()) => term()}

  @doc """
  Returns the `first`, `prev`, `next`, and `last` links of a page of `path`,
  each keeping the collection's `filter`, such as `%{email: "ada"}` (D54).
  """
  @spec links(String.t(), page(), non_neg_integer(), %{atom() => String.t()}) ::
          %{atom() => String.t() | nil}
  def links(path, %{number: number, size: size}, total, filter \\ %{}) do
    last = max(div(total + size - 1, size), 1)
    link = &link(path, &1, size, filter)

    %{
      first: link.(1),
      prev: if(number > 1, do: link.(min(number - 1, last))),
      next: if(number < last, do: link.(number + 1)),
      last: link.(last)
    }
  end

  @doc "Returns the collection `meta`, with the total number of entries."
  @spec meta(non_neg_integer()) :: %{total: non_neg_integer()}
  def meta(total), do: %{total: total}

  defp link(path, number, size, filter) do
    filters =
      for {name, value} <- Enum.sort(filter), do: "filter[#{name}]=#{URI.encode_www_form(value)}&"

    "#{path}?#{filters}page[number]=#{number}&page[size]=#{size}"
  end
end
