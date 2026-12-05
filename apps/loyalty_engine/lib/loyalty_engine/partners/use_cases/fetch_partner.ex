defmodule LoyaltyEngine.Partners.UseCases.FetchPartner do
  @moduledoc """
  Use case that fetches a partner by public id. An id that is not a UUID
  cannot belong to a partner, so it is not found without a lookup.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.PublicId
  alias LoyaltyEngine.Partners.Partner
  alias LoyaltyEngine.Partners.Ports.PartnerFetcher

  @doc "Fetches through the `partner_fetcher` configured for `LoyaltyEngine.Partners`."
  @spec call(term()) :: {:ok, Partner.t()} | {:error, :not_found}
  def call(public_id) do
    with {:ok, uuid} <- PublicId.cast(public_id), do: partner_fetcher().fetch(uuid)
  end

  @spec partner_fetcher() :: PartnerFetcher.t()
  defp partner_fetcher, do: Config.fetch!(LoyaltyEngine.Partners, :partner_fetcher)
end
