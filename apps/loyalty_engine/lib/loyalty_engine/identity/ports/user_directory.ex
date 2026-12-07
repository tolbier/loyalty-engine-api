defmodule LoyaltyEngine.Identity.Ports.UserDirectory do
  @moduledoc "Outbound port that lists the users of a partner (D59)."

  alias LoyaltyEngine.Identity.User

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "The users of the partner with the public id, oldest first."
  @callback list_users_by_partner(partner_id :: Ecto.UUID.t()) :: [User.t()]
end
