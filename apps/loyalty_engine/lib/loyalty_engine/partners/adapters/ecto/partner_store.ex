defmodule LoyaltyEngine.Partners.Adapters.Ecto.PartnerStore do
  @moduledoc """
  Ecto store of partners, which implements the `PartnerRegistrar`,
  `PartnerFetcher`, and `PartnerCatalog` ports. It translates the unique name index into
  `{:error, :name_taken}`.
  """

  @behaviour LoyaltyEngine.Partners.Ports.PartnerRegistrar
  @behaviour LoyaltyEngine.Partners.Ports.PartnerFetcher
  @behaviour LoyaltyEngine.Partners.Ports.PartnerCatalog

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Partners.Partner

  @impl true
  @spec register(Ecto.Changeset.t()) :: {:ok, Partner.t()} | {:error, :name_taken}
  def register(changeset) do
    case Repo.insert(changeset) do
      {:ok, partner} -> {:ok, partner}
      {:error, %Ecto.Changeset{errors: [name: _unique]}} -> {:error, :name_taken}
    end
  end

  @impl true
  @spec fetch(Ecto.UUID.t()) :: {:ok, Partner.t()} | {:error, :not_found}
  def fetch(public_id) do
    case Repo.get_by(Partner, public_id: public_id) do
      %Partner{} = partner -> {:ok, partner}
      nil -> {:error, :not_found}
    end
  end

  @impl true
  @spec list(Page.t()) :: Page.result(Partner.t())
  def list(page) do
    entries =
      Repo.all(from p in Partner, order_by: p.id, limit: ^page.size, offset: ^Page.offset(page))

    %{entries: entries, total: Repo.aggregate(Partner, :count)}
  end

  @impl true
  @spec list_by_ids([Ecto.UUID.t()]) :: [Partner.t()]
  def list_by_ids(ids),
    do: Repo.all(from p in Partner, where: p.public_id in ^ids, order_by: p.id)

  @impl true
  @spec count() :: non_neg_integer()
  def count, do: Repo.aggregate(Partner, :count)
end
