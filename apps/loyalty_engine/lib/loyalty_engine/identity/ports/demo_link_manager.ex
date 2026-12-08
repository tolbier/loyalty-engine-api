defmodule LoyaltyEngine.Identity.Ports.DemoLinkManager do
  @moduledoc """
  Outbound port of `ManageDemoLinks` and `SignIn` (D65): it stores a user's
  permanent demo link by the hash of its secret, at most one per user, finds
  the operator of one without using it up, and deletes it.
  """

  alias LoyaltyEngine.Identity.User

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Stores the user's demo link, replacing the one they had."
  @callback replace_demo_link(User.t(), hash :: binary()) :: :ok

  @doc "Finds the operator of a demo link; anyone else's is not found."
  @callback fetch_demo_user(hash :: binary()) :: {:ok, User.t()} | {:error, :not_found}

  @doc "Deletes the user's demo link."
  @callback delete_demo_link(User.t()) :: :ok | {:error, :not_found}
end
