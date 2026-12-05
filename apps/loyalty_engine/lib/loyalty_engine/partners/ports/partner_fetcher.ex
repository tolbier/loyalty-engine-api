defmodule LoyaltyEngine.Partners.Ports.PartnerFetcher do
  @moduledoc "Outbound port that fetches partners."

  alias LoyaltyEngine.Partners.Partner

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Fetches a partner by public id."
  @callback fetch(Ecto.UUID.t()) :: {:ok, Partner.t()} | {:error, :not_found}
end
