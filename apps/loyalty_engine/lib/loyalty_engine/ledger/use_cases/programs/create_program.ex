defmodule LoyaltyEngine.Ledger.UseCases.Programs.CreateProgram do
  @moduledoc """
  Use case that creates a program of a partner with its system accounts. It
  validates the data with `Program.create_changeset/2` and leaves the unique
  currency to the store.
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.PublicId
  alias LoyaltyEngine.Ledger.Ports.Programs.ProgramCreator
  alias LoyaltyEngine.Ledger.Program

  @typedoc "Why a creation fails."
  @type error :: {:invalid, Program.errors()} | :currency_taken | :partner_not_found

  @doc "Creates through the `program_creator` configured for `LoyaltyEngine.Ledger`."
  @spec call(term(), term()) :: {:ok, Program.t()} | {:error, error()}
  def call(partner_id, attrs) do
    with {:ok, partner_id} <- partner(partner_id) do
      changeset = Program.create_changeset(partner_id, attrs)

      if changeset.valid?,
        do: program_creator().create(changeset),
        else: {:error, {:invalid, Program.error_codes(changeset)}}
    end
  end

  defp partner(partner_id) do
    with {:error, :not_found} <- PublicId.cast(partner_id), do: {:error, :partner_not_found}
  end

  @spec program_creator() :: ProgramCreator.t()
  defp program_creator, do: Config.fetch!(LoyaltyEngine.Ledger, :program_creator)
end
