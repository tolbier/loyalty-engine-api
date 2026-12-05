defmodule LoyaltyEngine.Partners.Adapters.Ecto.PartnerStore do
  @moduledoc """
  Ecto store of partners, which implements the `PartnerRegistrar` and
  `PartnerFetcher` ports. It translates the unique name index into
  `{:error, :name_taken}`.
  """

  @behaviour LoyaltyEngine.Partners.Ports.PartnerRegistrar
  @behaviour LoyaltyEngine.Partners.Ports.PartnerFetcher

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
end
