defmodule LoyaltyEngine.Partners do
  @moduledoc """
  Public facade of the partners context, which owns the partners: the
  companies whose programs live in `Ledger` and whose staff in `Identity`
  (D45). Other contexts refer to a partner by its public id.
  """

  use Boundary, deps: [LoyaltyEngine.Infrastructure], exports: [Partner]

  alias LoyaltyEngine.Partners.Partner
  alias LoyaltyEngine.Partners.UseCases.FetchPartner
  alias LoyaltyEngine.Partners.UseCases.ListPartners
  alias LoyaltyEngine.Partners.UseCases.RegisterPartner

  # Created by the migration that adds partners; it owns the demo program.
  @demo_partner_id "00000000-0000-4000-8000-000000000001"

  @doc """
  Registers a partner. Returns `{:error, {:invalid, errors}}` with one error
  code per invalid field, or `{:error, :name_taken}`.
  """
  @spec register(term()) :: {:ok, Partner.t()} | {:error, RegisterPartner.error()}
  defdelegate register(attrs), to: RegisterPartner, as: :call

  @doc "Fetches a partner by public id, or returns `{:error, :not_found}`."
  @spec fetch_partner(term()) :: {:ok, Partner.t()} | {:error, :not_found}
  defdelegate fetch_partner(public_id), to: FetchPartner, as: :call

  @doc """
  Lists every partner one page at a time, in the order of registration, for
  the operator (D49). The page has optional `:number` and `:size` values
  (D18); invalid ones return `{:error, :invalid_page}`.
  """
  @spec list_partners(term()) :: {:ok, ListPartners.listing()} | {:error, :invalid_page}
  defdelegate list_partners(page_attrs), to: ListPartners, as: :call

  @doc "The partners of the given public ids, by id; unknown ids are left out."
  @spec list_partners_by_ids([term()]) :: %{Ecto.UUID.t() => Partner.t()}
  defdelegate list_partners_by_ids(ids), to: ListPartners, as: :by_ids

  @doc """
  The public id of the demo partner, which owns the demo program and acts for
  the requests that carry no partner until step 7.9 requires one.
  """
  @spec demo_partner_id() :: Ecto.UUID.t()
  def demo_partner_id, do: @demo_partner_id
end
