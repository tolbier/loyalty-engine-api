defmodule LoyaltyEngineApi.JsonApi.ResourceId do
  @moduledoc """
  The ids the HTTP application makes itself, in the UUID format every
  resource id has (D17): a demo delivery's, and an audit subject's for a
  change recorded each time it happens.
  """

  @typedoc "A resource's id, a UUID in its canonical text form."
  @type t :: String.t()

  @doc "A new random UUID, version 4."
  @spec generate() :: t()
  def generate do
    <<a::48, _::4, b::12, _::2, c::62>> = :crypto.strong_rand_bytes(16)
    <<hex::binary-size(32)>> = Base.encode16(<<a::48, 4::4, b::12, 2::2, c::62>>, case: :lower)

    <<p1::binary-8, p2::binary-4, p3::binary-4, p4::binary-4, p5::binary-12>> = hex
    Enum.join([p1, p2, p3, p4, p5], "-")
  end
end
