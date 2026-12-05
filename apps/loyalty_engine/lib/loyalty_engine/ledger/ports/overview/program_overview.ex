defmodule LoyaltyEngine.Ledger.Ports.Overview.ProgramOverview do
  @moduledoc "Outbound port of the operator's views (D49) that reads the programs of partners."

  alias LoyaltyEngine.Ledger.Program

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Returns the programs of each given partner that has any, in the order of creation."
  @callback list_by_partners([Ecto.UUID.t()]) :: %{Ecto.UUID.t() => [Program.t()]}
end
