defmodule LoyaltyEngine.Ledger.Ports.Reconciliation.LedgerReconciler do
  @moduledoc """
  Outbound port that reconciles the whole ledger (D34): it checks that the
  entries of every transaction sum to zero per currency, and that every member
  balance equals the sum of its entries. It reports discrepancies and never
  corrects anything.
  """

  alias LoyaltyEngine.Ledger.Discrepancy

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Returns the discrepancies found, or `[]` when the ledger reconciles."
  @callback reconcile() :: {:ok, [Discrepancy.t()]}
end
