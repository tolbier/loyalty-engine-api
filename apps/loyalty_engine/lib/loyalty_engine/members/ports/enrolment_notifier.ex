defmodule LoyaltyEngine.Members.Ports.EnrolmentNotifier do
  @moduledoc "Outbound port of the client that tells a customer a partner enrolled them."

  alias LoyaltyEngine.Members.Enrolment

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Sends the notice to the email of the enrolment, naming the partner."
  @callback notify(Enrolment.t(), partner_name :: String.t()) :: :ok | {:error, term()}
end
