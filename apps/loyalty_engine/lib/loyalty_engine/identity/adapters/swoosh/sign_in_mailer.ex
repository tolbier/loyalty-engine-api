defmodule LoyaltyEngine.Identity.Adapters.Swoosh.SignInMailer do
  @moduledoc """
  Sends sign-in links by email with Swoosh, implementing the
  `SignInLinkSender` port, through the shared `Infrastructure.Mailer`.
  """

  @behaviour LoyaltyEngine.Identity.Ports.SignInLinkSender

  import Swoosh.Email

  alias LoyaltyEngine.Infrastructure.Mailer

  @impl true
  @spec deliver(String.t(), String.t()) :: :ok | {:error, term()}
  def deliver(email, link) do
    message =
      new()
      |> to(email)
      |> from(Mailer.sender())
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
