defmodule LoyaltyEngine.Ledger.Ports.ProgramDirectory do
  @moduledoc "Outbound port of `ListPrograms`: it reads a partner's programs."

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Ledger.Program

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Returns a page of the partner's programs, in a stable order by insertion,
  and their total number.
  """
  @callback list_by_partner(Ecto.UUID.t(), Page.t()) :: Page.result(Program.t())
end
