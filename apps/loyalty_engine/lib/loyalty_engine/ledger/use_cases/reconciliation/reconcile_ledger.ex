defmodule LoyaltyEngine.Ledger.UseCases.Reconciliation.ReconcileLedger do
  @moduledoc """
  Use case that reconciles the ledger through the store (D34).
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.Discrepancy
  alias LoyaltyEngine.Ledger.Ports.Reconciliation.LedgerReconciler

  @doc "Reconciles through the `ledger_store` configured for `LoyaltyEngine.Ledger`."
  @spec call() :: {:ok, [Discrepancy.t()]}
  def call, do: ledger_store().reconcile()

  @spec ledger_store() :: LedgerReconciler.t()
  defp ledger_store, do: Config.fetch!(LoyaltyEngine.Ledger, :ledger_store)
end
