defmodule LoyaltyEngine.Identity.Adapters.Swoosh.SignInMailer do
  @moduledoc """
  Sends sign-in links by email with Swoosh, implementing the
  `SignInLinkSender` port, from "Loyalty Engine" at the configured
  `mail_from` address.
  """

  @behaviour LoyaltyEngine.Identity.Ports.SignInLinkSender

  import Swoosh.Email

  alias LoyaltyEngine.Identity.Adapters.Swoosh.Mailer
  alias LoyaltyEngine.Infrastructure.Config

  @impl true
  @spec deliver(String.t(), String.t()) :: :ok | {:error, term()}
  def deliver(email, link) do
    message =
      new()
      |> to(email)
      |> from({"Loyalty Engine", Config.fetch!(LoyaltyEngine.Identity, :mail_from)})
      |> subject("Sign in to Loyalty Engine")
      |> text_body("""
      Open this link to sign in to Loyalty Engine:

      #{link}

      The link works once, within 15 minutes. If you did not ask to sign in,
      ignore this email.
      """)

    case Mailer.deliver(message) do
      {:ok, _metadata} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end
end
