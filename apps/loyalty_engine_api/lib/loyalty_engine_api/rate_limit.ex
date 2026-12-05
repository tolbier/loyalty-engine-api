defmodule LoyaltyEngineApi.RateLimit do
  @moduledoc """
  Counts requests per key in fixed windows, in ETS (D42). One machine serves
  the API, so the counters need no shared store. The application supervises
  it.
  """

  use Hammer, backend: :ets
end
