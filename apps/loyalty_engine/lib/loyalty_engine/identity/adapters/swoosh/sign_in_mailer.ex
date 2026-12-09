defmodule LoyaltyEngine.Identity.Adapters.Swoosh.SignInMailer do
  @moduledoc """
  Sends sign-in links, invitations, and email verifications by email with Swoosh, implementing the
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

    send_message(message)
  end

  @impl true
  @spec deliver_invitation(String.t(), String.t(), String.t()) :: :ok | {:error, term()}
  def deliver_invitation(email, link, partner) do
    new()
    |> to(email)
    |> from(Mailer.sender())
    |> subject("You are invited to Loyalty Engine for #{partner}")
    |> text_body("""
    You have been invited to manage the loyalty program of #{partner} in
    Loyalty Engine. Open this link to sign in:

    #{link}

    The link works once, within 7 days. After that, ask for a new sign-in link
    on the sign-in page with this email.
    """)
    |> send_message()
  end

  @impl true
  @spec deliver_operator_invitation(String.t(), String.t()) :: :ok | {:error, term()}
  def deliver_operator_invitation(email, link) do
    new()
    |> to(email)
    |> from(Mailer.sender())
    |> subject("You are invited to operate Loyalty Engine")
    |> text_body("""
    You have been invited to operate Loyalty Engine, with access to every
    partner. Open this link to sign in:

    #{link}

    The link works once, within 7 days. After that, ask for a new sign-in link
    on the sign-in page with this email.
    """)
    |> send_message()
  end

  @impl true
  @spec deliver_email_verification(String.t(), String.t()) :: :ok | {:error, term()}
  def deliver_email_verification(email, link) do
    new()
    |> to(email)
    |> from(Mailer.sender())
    |> subject("Verify your email for Loyalty Engine")
    |> text_body("""
    Open this link to add this email to your Loyalty Engine account and see
    the points of the programs that enrolled it:

    #{link}

    The link works once, within 15 minutes. If you did not ask for it, ignore
    this email.
    """)
    |> send_message()
  end

  defp send_message(message) do
    case Mailer.deliver(message) do
      {:ok, _metadata} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end
end
