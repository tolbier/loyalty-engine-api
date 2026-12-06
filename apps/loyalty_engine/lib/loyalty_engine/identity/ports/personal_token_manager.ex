defmodule LoyaltyEngine.Identity.Ports.PersonalTokenManager do
  @moduledoc """
  Outbound port of `ManagePersonalTokens` (D42): it stores, lists, and deletes
  a user's personal tokens, by the hash of their secret.
  """

  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngine.Identity.UserToken

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Stores a new named personal token of a user."
  @callback insert_personal(User.t(), hash :: binary(), name :: String.t()) ::
              {:ok, UserToken.t()}

  @doc "Lists a user's personal tokens, oldest first."
  @callback list_personal(User.t()) :: [UserToken.t()]

  @doc "Deletes a personal token of a user by public id."
  @callback delete_personal(User.t(), Ecto.UUID.t()) :: :ok | {:error, :not_found}
end
