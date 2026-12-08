defmodule LoyaltyEngine.Partners.UseCases.RegisterPartner do
  @moduledoc """
  Use case that registers a partner. It validates the data with
  `Partner.create_changeset/1`, leaves the unique name to the store, and, in
  the same database transaction, tells the `registration_notifier`, which
  gives the partner its webhook endpoint (D62).
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Transaction
  alias LoyaltyEngine.Partners.Partner
  alias LoyaltyEngine.Partners.Ports.PartnerRegistrar
  alias LoyaltyEngine.Partners.Ports.RegistrationNotifier

  @typedoc "Why a registration fails."
  @type error :: {:invalid, Partner.errors()} | :name_taken

  @doc "Registers through the `partner_registrar` configured for `LoyaltyEngine.Partners`."
  @spec call(term()) :: {:ok, Partner.t()} | {:error, error()}
  def call(attrs) do
    changeset = Partner.create_changeset(attrs)

    if changeset.valid?,
      do: Transaction.run(fn -> register(changeset) end),
      else: {:error, {:invalid, Partner.error_codes(changeset)}}
  end

  defp register(changeset) do
    with {:ok, partner} <- partner_registrar().register(changeset) do
      :ok = registration_notifier().notify(partner)
      {:ok, partner}
    end
  end

  @spec partner_registrar() :: PartnerRegistrar.t()
  defp partner_registrar, do: Config.fetch!(LoyaltyEngine.Partners, :partner_registrar)

  @spec registration_notifier() :: RegistrationNotifier.t()
  defp registration_notifier, do: Config.fetch!(LoyaltyEngine.Partners, :registration_notifier)
end
