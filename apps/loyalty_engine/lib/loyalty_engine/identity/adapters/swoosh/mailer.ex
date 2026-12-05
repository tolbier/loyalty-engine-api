defmodule LoyaltyEngine.Identity.Adapters.Swoosh.Mailer do
  @moduledoc """
  The Swoosh mailer of the sign-in emails. Its adapter is configured per
  environment: the local mailbox, the test adapter, or Resend (D42).
  """

  use Swoosh.Mailer, otp_app: :loyalty_engine
end
