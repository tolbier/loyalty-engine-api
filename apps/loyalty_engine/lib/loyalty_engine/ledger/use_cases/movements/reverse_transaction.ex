defmodule LoyaltyEngine.Ledger.UseCases.Movements.ReverseTransaction do
  @moduledoc """
  Use case that reverses an earn or a redemption with a compensating
  transaction. It validates the request and leaves the atomic, idempotent
  reversal to the store (D27, D28, D32).
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Ledger.Ports.Movements.TransactionReverser
  alias LoyaltyEngine.Ledger.RequestFields
  alias LoyaltyEngine.Ledger.ReversalRequest
  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "Why a reversal fails."
  @type error :: {:invalid, ReversalRequest.errors()} | TransactionReverser.error()

  @doc "Reverses through the `transaction_reverser` configured for `LoyaltyEngine.Ledger`."
  @spec call(Ecto.UUID.t(), term(), RequestFields.actor()) ::
          {:ok, Transaction.t()} | {:error, error()}
  def call(partner_id, attrs, actor \\ nil) do
    with {:ok, request} <- RequestFields.put_actor(ReversalRequest.parse(attrs), actor) do
      transaction_reverser().reverse(partner_id, request)
    end
  end

  @spec transaction_reverser() :: TransactionReverser.t()
  defp transaction_reverser, do: Config.fetch!(LoyaltyEngine.Ledger, :transaction_reverser)
end
