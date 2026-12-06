defmodule LoyaltyEngine.Audit.UseCases.ListEntries do
  @moduledoc """
  Use case that lists the audit log for the operator (D57), newest first,
  one page at a time, optionally for one partner.
  """

  alias LoyaltyEngine.Audit.Entry
  alias LoyaltyEngine.Audit.Ports.EntryCatalog
  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Infrastructure.PublicId

  @typedoc "The entries of a page, their total, and the page."
  @type listing :: %{entries: [Entry.t()], total: non_neg_integer(), page: Page.t()}

  @typedoc "Which entries to list: all, or those of the partner of a public id."
  @type filter :: %{optional(:partner_id) => term()}

  @doc """
  Validates the page with `Page.new/1` and lists it through the
  `entry_catalog`. A partner id that is not a UUID matches no entry.
  """
  @spec call(term(), filter()) :: {:ok, listing()} | {:error, :invalid_page}
  def call(page_attrs, filter) do
    with {:ok, page} <- Page.new(page_attrs) do
      case partner_filter(filter) do
        {:ok, filter} -> {:ok, Map.put(entry_catalog().list_entries(page, filter), :page, page)}
        :none -> {:ok, %{entries: [], total: 0, page: page}}
      end
    end
  end

  defp partner_filter(%{partner_id: id}) do
    case PublicId.cast(id) do
      {:ok, uuid} -> {:ok, %{partner_id: uuid}}
      {:error, :not_found} -> :none
    end
  end

  defp partner_filter(_filter), do: {:ok, %{}}

  @spec entry_catalog() :: EntryCatalog.t()
  defp entry_catalog, do: Config.fetch!(LoyaltyEngine.Audit, :entry_catalog)
end
