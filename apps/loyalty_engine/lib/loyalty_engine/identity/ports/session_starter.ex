defmodule LoyaltyEngine.Identity.Ports.SessionStarter do
  @moduledoc """
  Outbound port of `SignIn` (D42, D51): it redeems the token of a sign-in link
  or an invitation, links the user to their member, stores the new session, and deletes it on sign-out, all by
  the hash of their secrets.
  """

  alias LoyaltyEngine.Identity.User

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Deletes the sign-in link token when it was issued at or after `valid_since`,
  and returns its user, so it is used once even by concurrent requests. It
  joins the caller's transaction when there is one.
  """
  @callback redeem_link(hash :: binary(), valid_since :: DateTime.t()) ::
              {:ok, User.t()} | {:error, :not_found}

  @doc "Redeems an invitation token as `redeem_link/2` does a link's."
  @callback redeem_invitation(hash :: binary(), valid_since :: DateTime.t()) ::
              {:ok, User.t()} | {:error, :not_found}

  @doc """
  Links the user to the member with the public id, unless it already is, and
  returns the user with their links (D67). It joins the caller's transaction.
  """
  @callback link_member(User.t(), member_id :: Ecto.UUID.t()) :: User.t()

  @doc """
  Stores a new session of a user and records it as their last sign-in (D64).
  """
  @callback insert_session(User.t(), hash :: binary()) :: :ok

  @doc "Deletes a session, if it exists."
  @callback delete_session(hash :: binary()) :: :ok
end
