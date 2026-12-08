defmodule LoyaltyEngine.Partners.Ports.RegistrationNotifier do
  @moduledoc """
  Outbound port of `RegisterPartner`: it tells another context a partner was
  registered, in the registration's database transaction, such as the
  webhooks, which give the partner its endpoint at the demo receiver (D62).
  """

  alias LoyaltyEngine.Partners.Partner

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Handles the registered partner; a failure raises and rolls the registration back."
  @callback notify(Partner.t()) :: :ok
end
