defmodule LoyaltyEngine.Ledger.Ports.ProgramCreator do
  @moduledoc """
  Outbound port of `CreateProgram`, which onboarding a partner calls (D51): it
  creates a program with its system accounts, `issuance` and `redemption`,
  together or not at all (D24).
  """

  alias LoyaltyEngine.Ledger.Program

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Creates the program of a valid changeset and its system accounts. Returns
  `{:error, :currency_taken}` when another program has the currency.
  """
  @callback create(Ecto.Changeset.t()) :: {:ok, Program.t()} | {:error, :currency_taken}
end
