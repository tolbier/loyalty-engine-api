defmodule LoyaltyEngine.Ledger.UseCases.Programs.ListPrograms do
  @moduledoc "Use case that lists the programs of a partner, one page at a time."

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Ledger.Ports.ProgramDirectory
  alias LoyaltyEngine.Ledger.Program

  @typedoc "The programs of a page, their total number, and the page."
  @type listing :: %{entries: [Program.t()], total: non_neg_integer(), page: Page.t()}

  @doc """
  Validates the page with `Page.new/1` and lists it through the
  `program_directory` configured for `LoyaltyEngine.Ledger`.
  """
  @spec call(Ecto.UUID.t(), term()) :: {:ok, listing()} | {:error, :invalid_page}
  def call(partner_id, page_attrs) do
    with {:ok, page} <- Page.new(page_attrs) do
      {:ok, Map.put(program_directory().list_by_partner(partner_id, page), :page, page)}
    end
  end

  @spec program_directory() :: ProgramDirectory.t()
  defp program_directory, do: Config.fetch!(LoyaltyEngine.Ledger, :program_directory)
end
