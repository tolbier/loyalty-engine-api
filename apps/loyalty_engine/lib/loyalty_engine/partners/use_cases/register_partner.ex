defmodule LoyaltyEngine.Partners.UseCases.RegisterPartner do
  @moduledoc """
  Use case that registers a partner. It validates the data with
  `Partner.create_changeset/1` and leaves the unique name to the store.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Partners.Partner
  alias LoyaltyEngine.Partners.Ports.PartnerRegistrar

  @typedoc "Why a registration fails."
  @type error :: {:invalid, Partner.errors()} | :name_taken

  @doc "Registers through the `partner_registrar` configured for `LoyaltyEngine.Partners`."
  @spec call(term()) :: {:ok, Partner.t()} | {:error, error()}
  def call(attrs) do
    changeset = Partner.create_changeset(attrs)

    if changeset.valid?,
      do: partner_registrar().register(changeset),
      else: {:error, {:invalid, Partner.error_codes(changeset)}}
  end

  @spec partner_registrar() :: PartnerRegistrar.t()
  defp partner_registrar, do: Config.fetch!(LoyaltyEngine.Partners, :partner_registrar)
end
