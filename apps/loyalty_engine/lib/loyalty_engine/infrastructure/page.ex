defmodule LoyaltyEngine.Infrastructure.Page do
  @moduledoc """
  A validated page of a collection (D18): a page `number` from 1 and a `size`
  from 1 to the configured `max_size`, with the first page of `default_size`
  items by default. `PAGE_DEFAULT_SIZE` and `PAGE_MAX_SIZE` set them, `20` and
  `100` when unset. The page's offset must fit in a PostgreSQL bigint. Any
  context that lists a collection receives one.
  """

  alias LoyaltyEngine.Infrastructure.Config

  @max_offset 9_223_372_036_854_775_807

  @enforce_keys [:number, :size]
  defstruct [:number, :size]

  @type t :: %__MODULE__{number: pos_integer(), size: pos_integer()}

  @typedoc "The entries of one page and the total number of entries."
  @type result(entry) :: %{entries: [entry], total: non_neg_integer()}

  @doc """
  Builds a page from optional `:number` and `:size` values. Returns
  `{:error, :invalid_page}` for values out of range or that are not integers.
  """
  @spec new(term()) :: {:ok, t()} | {:error, :invalid_page}
  def new(attrs) when is_map(attrs) do
    number = Map.get(attrs, :number, 1)
    size = Map.get(attrs, :size, Config.fetch!(__MODULE__, :default_size))

    if valid_number?(number) and valid_size?(size) and (number - 1) * size <= @max_offset,
      do: {:ok, %__MODULE__{number: number, size: size}},
      else: {:error, :invalid_page}
  end

  def new(_attrs), do: {:error, :invalid_page}

  @doc "The number of entries before the page."
  @spec offset(t()) :: non_neg_integer()
  def offset(%__MODULE__{number: number, size: size}), do: (number - 1) * size

  defp valid_number?(number), do: is_integer(number) and number >= 1

  defp valid_size?(size),
    do: is_integer(size) and size in 1..Config.fetch!(__MODULE__, :max_size)
end
