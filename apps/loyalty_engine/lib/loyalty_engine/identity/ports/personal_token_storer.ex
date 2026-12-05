defmodule LoyaltyEngine.Identity.Ports.PersonalTokenStorer do
  @moduledoc """
  Outbound port that stores a user's personal tokens by the hash of their
  secret, for `ManagePersonalTokens` and `Authenticate`.
  """

  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Stores a new named token of a user."
  @callback insert(User.t(), hash :: binary(), name :: String.t()) :: {:ok, UserToken.t()}

  @doc "Returns the user of a token, which is valid until it is deleted."
  @callback fetch_user(hash :: binary()) :: {:ok, User.t()} | {:error, :not_found}

  @doc "Lists a user's tokens, oldest first."
  @callback list(User.t()) :: [UserToken.t()]

  @doc "Deletes a token of a user by public id."
  @callback delete(User.t(), Ecto.UUID.t()) :: :ok | {:error, :not_found}
end
