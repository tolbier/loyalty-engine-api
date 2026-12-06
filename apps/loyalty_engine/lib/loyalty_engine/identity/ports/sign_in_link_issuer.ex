defmodule LoyaltyEngine.Identity.Ports.SignInLinkIssuer do
  @moduledoc """
  Outbound port of `RequestSignInLink` (D42): it finds the user of an email
  and stores the token of their new sign-in link by the hash of its secret.
  """

  alias LoyaltyEngine.Identity.User

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Finds the user with an email, without regard to case."
  @callback fetch_user_by_email(String.t()) :: {:ok, User.t()} | {:error, :not_found}

  @doc "Stores the token of a new sign-in link of a user."
  @callback insert_link(User.t(), hash :: binary()) :: :ok
end
