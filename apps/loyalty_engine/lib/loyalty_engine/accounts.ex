defmodule LoyaltyEngine.Accounts do
  @moduledoc """
  Public facade of the accounts context, which owns the members. Registering a
  member also opens their wallet in the `Loyalty` context.
  """

  # Accounts opens wallets through the Loyalty facade; Loyalty never calls back.
  use Boundary, deps: [LoyaltyEngine.Infrastructure, LoyaltyEngine.Loyalty], exports: [Member]

  alias LoyaltyEngine.Accounts.UseCases.RegisterMember

  @doc """
  Registers a member with their wallet.

  Returns `{:error, {:invalid, errors}}` with one error code per invalid field,
  or `{:error, :email_taken}` when the email is already used.
  """
  @spec register(term()) :: {:ok, RegisterMember.registered()} | {:error, RegisterMember.error()}
  defdelegate register(attrs), to: RegisterMember, as: :call
end
