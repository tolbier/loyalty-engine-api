defmodule LoyaltyEngine.Ledger.Adapters.Ecto.ProgramStore do
  @moduledoc """
  Ecto store of programs, which implements the `ProgramCreator` and
  `ProgramLister` ports, and `ProgramOverview` for the operator (D49). It creates a program and its system accounts in one
  database transaction, and translates the unique currency index into
  `{:error, :currency_taken}`.
  """

  @behaviour LoyaltyEngine.Ledger.Ports.Programs.ProgramCreator
  @behaviour LoyaltyEngine.Ledger.Ports.Programs.ProgramLister
  @behaviour LoyaltyEngine.Ledger.Ports.Overview.ProgramOverview

  import Ecto.Query, only: [from: 2]

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Ledger.Account
  alias LoyaltyEngine.Ledger.Program

  @system_kinds [:issuance, :redemption]

  @impl true
  @spec create(Ecto.Changeset.t()) :: {:ok, Program.t()} | {:error, :currency_taken}
  def create(changeset) do
    Repo.transact(fn ->
      case Repo.insert(changeset) do
        {:ok, program} ->
          Enum.each(@system_kinds, &Repo.insert!(%Account{kind: &1, program_id: program.id}))
          {:ok, program}

        {:error, %Ecto.Changeset{errors: [currency: _unique]}} ->
          {:error, :currency_taken}
      end
    end)
  end

  @impl true
  @spec list_by_partner(Ecto.UUID.t(), Page.t()) :: Page.result(Program.t())
  def list_by_partner(partner_id, page) do
    query = from p in Program, where: p.partner_id == ^partner_id

    entries =
      Repo.all(from p in query, order_by: p.id, limit: ^page.size, offset: ^Page.offset(page))

    %{entries: entries, total: Repo.aggregate(query, :count)}
  end

  @impl true
  @spec list_by_partners([Ecto.UUID.t()]) :: %{Ecto.UUID.t() => [Program.t()]}
  def list_by_partners(partner_ids) do
    from(p in Program, where: p.partner_id in ^partner_ids, order_by: p.id)
    |> Repo.all()
    |> Enum.group_by(& &1.partner_id)
  end
end
