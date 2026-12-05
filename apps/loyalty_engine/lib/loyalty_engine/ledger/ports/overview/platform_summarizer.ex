defmodule LoyaltyEngine.Ledger.Ports.Overview.PlatformSummarizer do
  @moduledoc """
  Outbound port of the operator's platform summary: the points totals of every
  program of every partner, with one aggregate query.
  """

  alias LoyaltyEngine.Ledger.Ports.Activity.ActivitySummarizer

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "The totals of every program, as a partner's activity sums them, in the order of creation."
  @callback platform_totals() :: [ActivitySummarizer.program_totals()]
end
