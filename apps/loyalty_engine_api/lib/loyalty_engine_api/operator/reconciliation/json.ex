defmodule LoyaltyEngineApi.Operator.Reconciliation.JSON do
  @moduledoc """
  Renders the reconciliation of the ledger (D55) as one JSON:API
  `reconciliations` resource, whose id is always `ledger`: whether the ledger
  reconciles and each discrepancy, whose subject is a transaction or an
  account named by its public id.
  """

  use LoyaltyEngineApi, :verified_routes

  @typedoc "A discrepancy of the reconciliation, as `Ledger.reconcile/0` returns it."
  @type discrepancy :: %{
          :kind => :unbalanced_transaction | :balance_mismatch,
          :subject_id => String.t() | nil,
          :currency => String.t() | nil,
          :expected => integer(),
          :actual => integer(),
          optional(atom()) => term()
        }

  @doc "A document with the reconciliation's discrepancies, none when the ledger reconciles."
  @spec show([discrepancy()]) :: map()
  def show(discrepancies) do
    %{
      data: %{
        type: "reconciliations",
        id: "ledger",
        attributes: %{
          reconciled: discrepancies == [],
          discrepancies: Enum.map(discrepancies, &discrepancy/1)
        },
        links: %{self: ~p"/api/v1/operator/reconciliation"}
      }
    }
  end

  defp discrepancy(discrepancy) do
    %{
      kind: Atom.to_string(discrepancy.kind),
      subject: %{type: subject_type(discrepancy.kind), id: discrepancy.subject_id},
      currency: discrepancy.currency,
      expected: discrepancy.expected,
      actual: discrepancy.actual
    }
  end

  defp subject_type(:unbalanced_transaction), do: "transactions"
  defp subject_type(:balance_mismatch), do: "accounts"
end
