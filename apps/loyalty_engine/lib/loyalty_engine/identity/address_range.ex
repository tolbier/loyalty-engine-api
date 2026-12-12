defmodule LoyaltyEngine.Identity.AddressRange do
  @moduledoc """
  A range of IPv4 or IPv6 addresses in CIDR notation, such as
  `203.0.113.0/24` or `2001:db8::/32`, from which an API key may be used
  (D47). A single address is the range of its full length, `/32` or `/128`. A
  range whose address has bits set after its prefix, such as
  `203.0.113.7/24`, is rejected rather than widened, since it is likely a
  mistake. An IPv4 range contains its addresses mapped into IPv6,
  `::ffff:a.b.c.d`.
  """

  import Bitwise

  @enforce_keys [:address, :prefix]
  defstruct [:address, :prefix]

  @typedoc "The first address of the range and the length of its prefix."
  @type t :: %__MODULE__{address: :inet.ip_address(), prefix: non_neg_integer()}

  @doc "Reads a range, or a single address, from its text."
  @spec parse(term()) :: {:ok, t()} | :error
  def parse(text) when is_binary(text) do
    with [address_text | prefix_text] <- text |> String.trim() |> String.split("/"),
         {:ok, address} <- :inet.parse_strict_address(String.to_charlist(address_text)),
         {:ok, prefix} <- prefix(prefix_text, bits(address)),
         true <- host_bits(address, prefix) == 0 do
      {:ok, %__MODULE__{address: address, prefix: prefix}}
    else
      _invalid -> :error
    end
  end

  def parse(_other), do: :error

  @doc "The canonical text of a range, always with its prefix."
  @spec to_string(t()) :: String.t()
  def to_string(%__MODULE__{address: address, prefix: prefix}),
    do: "#{:inet.ntoa(address)}/#{prefix}"

  @doc "Whether an address is in the range."
  @spec member?(t(), :inet.ip_address()) :: boolean()
  def member?(%__MODULE__{address: first, prefix: prefix}, address) do
    address = unmapped(address)

    tuple_size(address) == tuple_size(first) and
      to_integer(address) >>> (bits(first) - prefix) ==
        to_integer(first) >>> (bits(first) - prefix)
  end

  defp prefix([], bits), do: {:ok, bits}

  defp prefix([text], bits) do
    case Integer.parse(text) do
      {prefix, ""} when prefix in 0..bits//1 -> {:ok, prefix}
      _invalid -> :error
    end
  end

  defp prefix(_parts, _bits), do: :error

  defp host_bits(address, prefix),
    do: to_integer(address) &&& (1 <<< (bits(address) - prefix)) - 1

  defp unmapped({0, 0, 0, 0, 0, 0xFFFF, high, low}),
    do: {high >>> 8, high &&& 0xFF, low >>> 8, low &&& 0xFF}

  defp unmapped(address), do: address

  defp bits(address) when tuple_size(address) == 4, do: 32
  defp bits(address) when tuple_size(address) == 8, do: 128

  defp to_integer(address) when tuple_size(address) == 4, do: from_parts(address, 8)
  defp to_integer(address) when tuple_size(address) == 8, do: from_parts(address, 16)

  defp from_parts(address, width),
    do: address |> Tuple.to_list() |> Enum.reduce(0, &(&2 <<< width ||| &1))
end
