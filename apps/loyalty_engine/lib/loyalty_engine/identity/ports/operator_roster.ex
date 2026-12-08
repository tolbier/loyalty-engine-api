defmodule LoyaltyEngine.Identity.Ports.OperatorRoster do
  @moduledoc """
  Outbound port of `ManageOperators` (D64): it lists the operators, makes a
  user of no role an operator, and takes the role away with every token of
  the user.
  """

  alias LoyaltyEngine.Identity.User

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "The operators, oldest first."
  @callback list_operators() :: [User.t()]

  @doc """
  Makes the user with the email, without regard to case, an operator, when
  they have no role, as a revoked operator has. Any other user answers
  `{:error, :email_taken}`, and no user `{:error, :not_found}`.
  """
  @callback grant_operator(email :: String.t()) ::
              {:ok, User.t()} | {:error, :email_taken | :not_found}

  @doc """
  Locks, until the end of the caller's transaction, the users of the public
  ids that are still operators, in a fixed order so that two revocations
  cannot deadlock, and returns them.
  """
  @callback lock_operators([Ecto.UUID.t()]) :: [User.t()]

  @doc "Takes the operator role from a user and deletes every token they have."
  @callback revoke_operator(User.t()) :: User.t()
end
