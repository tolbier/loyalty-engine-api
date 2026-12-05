defmodule LoyaltyEngine.Partners.Ports.PartnerRegistrar do
  @moduledoc "Outbound port that registers new partners."

  alias LoyaltyEngine.Partners.Partner

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Creates a partner from a valid changeset. Returns `{:error, :name_taken}`
  when another partner has the same name, without regard to case. It joins
  the caller's transaction when there is one.
  """
  @callback register(Ecto.Changeset.t()) :: {:ok, Partner.t()} | {:error, :name_taken}
end
