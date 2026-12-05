defmodule LoyaltyEngine.Identity.Ports.SignInLinkSender do
  @moduledoc "Outbound port that sends a sign-in link to a user's email."

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Sends the link to the email address."
  @callback deliver(email :: String.t(), link :: String.t()) :: :ok | {:error, term()}
end
