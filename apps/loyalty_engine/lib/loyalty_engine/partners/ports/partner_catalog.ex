defmodule LoyaltyEngine.Partners.Ports.PartnerCatalog do
  @moduledoc """
  Outbound port of the operator's views of every partner (D49): it lists the
  partners one page at a time, and those of some ids, and counts them.
  """

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Partners.Partner

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Returns a page of every partner, in the order of registration, and their total."
  @callback list(Page.t()) :: Page.result(Partner.t())

  @doc "Returns the partners with the given public ids; unknown ids are left out."
  @callback list_by_ids([Ecto.UUID.t()]) :: [Partner.t()]

  @doc "Returns the number of partners."
  @callback count() :: non_neg_integer()
end
