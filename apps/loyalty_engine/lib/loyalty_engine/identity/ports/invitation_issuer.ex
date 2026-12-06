defmodule LoyaltyEngine.Identity.Ports.InvitationIssuer do
  @moduledoc """
  Outbound port of `InviteUser` (D51): it stores the token of a new user's
  invitation by the hash of its secret.
  """

  alias LoyaltyEngine.Identity.User

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Stores the token of a new user's invitation."
  @callback insert_invitation(User.t(), hash :: binary()) :: :ok
end
