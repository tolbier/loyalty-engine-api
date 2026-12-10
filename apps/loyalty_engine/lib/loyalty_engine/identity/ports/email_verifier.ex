defmodule LoyaltyEngine.Identity.Ports.EmailVerifier do
  @moduledoc """
  Outbound port of `AddEmail` and `VerifyEmail` (D67): it stores the token of
  a link sent to another email of a user, with that email, and redeems it, by
  the hash of its secret.
  """

  alias LoyaltyEngine.Identity.User

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Stores the token of a link that verifies the email for the user, and
  deletes every user's verification tokens issued before `valid_since`, so
  the email of an unopened link is not kept.
  """
  @callback insert_email_verification(
              User.t(),
              email :: String.t(),
              hash :: binary(),
              valid_since :: DateTime.t()
            ) :: :ok

  @doc """
  Deletes the verification token when it was issued at or after
  `valid_since`, and returns its user and email, so it is used once even by
  concurrent requests. It joins the caller's transaction.
  """
  @callback redeem_email_verification(hash :: binary(), valid_since :: DateTime.t()) ::
              {:ok, User.t(), email :: String.t()} | {:error, :not_found}
end
