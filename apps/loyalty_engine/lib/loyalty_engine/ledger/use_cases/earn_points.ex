defmodule LoyaltyEngine.Ledger.UseCases.EarnPoints do
  @moduledoc """
  Use case that earns points for a member's wallet in a program. It validates
  the request and leaves the atomic, idempotent movement to the store (D27,
  D28). A wallet id that is not a UUID cannot belong to a wallet, so it is not
  found without a lookup.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.PublicId
  alias LoyaltyEngine.Ledger.EarnRequest
  alias LoyaltyEngine.Ledger.Ports.PointsEarner
  alias LoyaltyEngine.Ledger.Transaction

  @typedoc "Why an earn fails."
  @type error :: {:invalid, EarnRequest.errors()} | PointsEarner.error()

  @doc "Earns through the `ledger_store` configured for `LoyaltyEngine.Ledger`."
  @spec call(term()) :: {:ok, Transaction.t()} | {:error, error()}
  def call(attrs) do
    with {:ok, request} <- validate(attrs),
         {:ok, wallet_id} <- cast_wallet_id(request.wallet_id) do
      ledger_store().earn(%{request | wallet_id: wallet_id})
    end
  end

  defp validate(attrs) do
    with {:error, errors} <- EarnRequest.validate(attrs), do: {:error, {:invalid, errors}}
  end

  defp cast_wallet_id(wallet_id) do
    with {:error, :not_found} <- PublicId.cast(wallet_id), do: {:error, :wallet_not_found}
  end

  @spec ledger_store() :: PointsEarner.t()
  defp ledger_store, do: Config.fetch!(LoyaltyEngine.Ledger, :ledger_store)
end
