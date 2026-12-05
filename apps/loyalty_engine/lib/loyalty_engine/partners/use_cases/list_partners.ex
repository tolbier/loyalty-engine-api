defmodule LoyaltyEngine.Partners.UseCases.ListPartners do
  @moduledoc """
  Use case that lists every partner for the operator (D49), one page at a
  time, and the partners of some ids, so a view of members can name them.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Infrastructure.PublicId
  alias LoyaltyEngine.Partners.Partner
  alias LoyaltyEngine.Partners.Ports.PartnerCatalog

  @typedoc "The partners of a page, their total, and the page."
  @type listing :: %{entries: [Partner.t()], total: non_neg_integer(), page: Page.t()}

  @doc "Validates the page with `Page.new/1` and lists it through the `partner_catalog`."
  @spec call(term()) :: {:ok, listing()} | {:error, :invalid_page}
  def call(page_attrs) do
    with {:ok, page} <- Page.new(page_attrs),
         do: {:ok, Map.put(partner_catalog().list(page), :page, page)}
  end

  @doc "The partners of the given public ids, by id; ids that are not UUIDs are left out."
  @spec by_ids([term()]) :: %{Ecto.UUID.t() => Partner.t()}
  def by_ids(ids) do
    uuids = for id <- ids, {:ok, uuid} <- [PublicId.cast(id)], uniq: true, do: uuid
    uuids |> partner_catalog().list_by_ids() |> Map.new(&{&1.public_id, &1})
  end

  @doc "The number of partners, through the `partner_catalog`."
  @spec count() :: non_neg_integer()
  def count, do: partner_catalog().count()

  @spec partner_catalog() :: PartnerCatalog.t()
  defp partner_catalog, do: Config.fetch!(LoyaltyEngine.Partners, :partner_catalog)
end
