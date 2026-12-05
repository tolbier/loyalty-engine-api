defmodule LoyaltyEngine.Identity.Ports.UserRegistrar do
  @moduledoc "Outbound port that registers new users."

  alias LoyaltyEngine.Identity.User

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Creates a user from a valid registration changeset. Returns
  `{:error, :email_taken}` when another user has the same email, without
  regard to case.
  """
  @callback register(Ecto.Changeset.t()) ::
              {:ok, User.t()} | {:error, :email_taken | :partner_not_found}
end
