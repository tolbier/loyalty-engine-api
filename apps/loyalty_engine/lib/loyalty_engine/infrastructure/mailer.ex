defmodule LoyaltyEngine.Infrastructure.Mailer do
  @moduledoc """
  The Swoosh mailer of every email the domain sends, such as sign-in links and
  enrolment notices. Its adapter is configured per environment: the local
  mailbox, the test adapter, or Resend (D42). The emails come from "Loyalty
  Engine" at the configured `mail_from` address.
  """

  use Swoosh.Mailer, otp_app: :loyalty_engine

  alias LoyaltyEngine.Infrastructure.Config

  @doc "The sender of every email: \"Loyalty Engine\" at the configured `mail_from`."
  @spec sender() :: {String.t(), String.t()}
  def sender, do: {"Loyalty Engine", Config.fetch!(LoyaltyEngine.Infrastructure, :mail_from)}
end
