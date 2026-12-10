defmodule LoyaltyEngine.Imports do
  @moduledoc """
  Public facade of the imports context (D68), which takes a partner's file of
  customers and operations on them. Accepting a file stores its rows as
  pending, and `Imports.Pipeline` applies its customers through the `Members`
  facade and then its operations through the `Ledger` facade.
  """

  use Boundary,
    deps: [LoyaltyEngine.Infrastructure, LoyaltyEngine.Ledger, LoyaltyEngine.Members],
    exports: [Import, Pipeline]

  alias LoyaltyEngine.Imports.Import
  alias LoyaltyEngine.Imports.ImportFile
  alias LoyaltyEngine.Imports.UseCases.AcceptFile

  @doc """
  Accepts a partner's JSON Lines file, uploaded by the actor, as an import
  with a pending row per line, or rejects it whole. Only the file's shape is
  checked: a value that breaks a rule of the members or the ledger is the
  outcome of its row.
  """
  @spec accept_file(Ecto.UUID.t(), binary(), Import.actor()) ::
          {:ok, Import.t()} | {:error, ImportFile.error()}
  defdelegate accept_file(partner_id, content, actor), to: AcceptFile, as: :call

  @doc "The size of the largest file, in bytes."
  @spec max_bytes() :: pos_integer()
  defdelegate max_bytes(), to: ImportFile

  @doc "The number of lines of the longest file."
  @spec max_lines() :: pos_integer()
  defdelegate max_lines(), to: ImportFile
end
