defmodule LoyaltyEngine.Identity.Ports.SignInLinkSender do
  @moduledoc "Outbound port that sends sign-in links and invitations to a user's email."

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Sends the link to the email address."
  @callback deliver(email :: String.t(), link :: String.t()) :: :ok | {:error, term()}

  @doc "Sends a new partner user's invitation, with its link and the partner's name (D51)."
  @callback deliver_invitation(email :: String.t(), link :: String.t(), partner :: String.t()) ::
              :ok | {:error, term()}

  @doc "Sends a new operator's invitation, with its link (D64)."
  @callback deliver_operator_invitation(email :: String.t(), link :: String.t()) ::
              :ok | {:error, term()}

  @doc "Sends the link that verifies another email of a member (D67)."
  @callback deliver_email_verification(email :: String.t(), link :: String.t()) ::
              :ok | {:error, term()}
end
