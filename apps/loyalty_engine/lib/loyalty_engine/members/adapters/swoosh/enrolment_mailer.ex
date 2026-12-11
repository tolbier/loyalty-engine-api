defmodule LoyaltyEngine.Members.Adapters.Swoosh.EnrolmentMailer do
  @moduledoc """
  Tells a customer by email that a partner enrolled them, implementing the
  `EnrolmentNotifier` port through the shared `Infrastructure.Mailer` (D46).
  """

  @behaviour LoyaltyEngine.Members.Ports.EnrolmentNotifier

  import Swoosh.Email

  alias LoyaltyEngine.Infrastructure.Mailer
  alias LoyaltyEngine.Members.Enrolment

  @impl true
  @spec notify(Enrolment.t(), String.t()) :: :ok | {:error, term()}
  def notify(%Enrolment{} = enrolment, partner_name) do
    message =
      new()
      |> to({enrolment.name, enrolment.member.email})
      |> from(Mailer.sender())
      |> subject("#{partner_name} enrolled you in its loyalty program")
      |> text_body("""
      Hello #{enrolment.name},

      #{partner_name} enrolled you in its loyalty program on Loyalty Engine,
      with the customer reference #{enrolment.customer_reference}. The points
      you earn with #{partner_name} are kept in your Loyalty Engine wallet.

      If you do not know #{partner_name}, ignore this email.
      """)

    case Mailer.deliver(message) do
      {:ok, _metadata} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end
end
