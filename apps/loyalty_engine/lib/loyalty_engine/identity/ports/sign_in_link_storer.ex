defmodule LoyaltyEngine.Identity.Ports.SignInLinkStorer do
  @moduledoc """
  Outbound port that stores the tokens of sign-in links and invitations by
  the hash of their secret, for `RequestSignInLink`, `InviteUser`, and
  `SignIn`.
  """

  alias LoyaltyEngine.Identity.User

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Stores the token of a new link of a user."
  @callback insert(User.t(), hash :: binary()) :: :ok

  @doc """
  Deletes the token when it was issued at or after `valid_since`, and returns
  its user, so it is used once even by concurrent requests. It joins the
  caller's transaction when there is one.
  """
  @callback redeem(hash :: binary(), valid_since :: DateTime.t()) ::
              {:ok, User.t()} | {:error, :not_found}

  @doc "Stores the token of a new user's invitation (D51)."
  @callback insert_invitation(User.t(), hash :: binary()) :: :ok

  @doc "Redeems an invitation token as `redeem/2` does a link's."
  @callback redeem_invitation(hash :: binary(), valid_since :: DateTime.t()) ::
              {:ok, User.t()} | {:error, :not_found}
end
