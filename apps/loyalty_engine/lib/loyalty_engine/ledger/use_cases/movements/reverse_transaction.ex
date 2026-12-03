defmodule LoyaltyEngine.Ledger.UseCases.Movements.ReverseTransaction do
  @moduledoc """
  Use case that reverses an earn or a redemption with a compensating
  transaction. It validates the request and leaves the atomic, idempotent
  reversal to the store (D27, D28, D32).
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.Ports.Movements.TransactionReverser
  alias LoyaltyEngine.Ledger.ReversalRequest
  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "Why a reversal fails."
  @type error :: {:invalid, ReversalRequest.errors()} | TransactionReverser.error()

  @doc "Reverses through the `ledger_store` configured for `LoyaltyEngine.Ledger`."
  @spec call(term()) :: {:ok, Transaction.t()} | {:error, error()}
  def call(attrs) do
    with {:ok, request} <- ReversalRequest.parse(attrs) do
      ledger_store().reverse(request)
    end
  end

  @spec ledger_store() :: TransactionReverser.t()
  defp ledger_store, do: Config.fetch!(LoyaltyEngine.Ledger, :ledger_store)
end
