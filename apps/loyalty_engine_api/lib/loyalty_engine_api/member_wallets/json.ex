defmodule LoyaltyEngineApi.MemberWallets.JSON do
  @moduledoc """
  Renders a member's own balances as `memberAccounts` and their movements as
  `memberMovements` (D67): each names its partner, program, and currency, and
  nothing a partner keeps for itself, such as its references, who recorded a
  movement, or the other accounts of its entries.
  """

  use LoyaltyEngineApi, :verified_routes

  alias LoyaltyEngine.Ledger
  alias LoyaltyEngineApi.JsonApi.Pagination

  @typedoc "The public ids of partners mapped to their names."
  @type partner_names :: %{String.t() => String.t()}

  @doc "A document with the member's accounts."
  @spec accounts([map()], partner_names()) :: map()
  def accounts(accounts, partner_names) do
    %{
      data: Enum.map(accounts, &account(&1, partner_names)),
      links: %{self: ~p"/api/v1/me/wallets"}
    }
  end

  @doc """
  A document with a page of the member's movements, its pagination links,
  and the total.
  """
  @spec movements(Ledger.member_transaction_listing(), partner_names()) :: map()
  def movements(%{entries: movements, total: total, page: page}, partner_names) do
    %{
      data: Enum.map(movements, &movement(&1, partner_names)),
      links: Pagination.links(~p"/api/v1/me/transactions", page, total),
      meta: Pagination.meta(total)
    }
  end

  defp account(account, partner_names) do
    %{
      type: "memberAccounts",
      id: account.public_id,
      attributes: Map.put(program(account.program, partner_names), :balance, account.balance)
    }
  end

  defp movement(movement, partner_names) do
    attributes =
      movement.program
      |> program(partner_names)
      |> Map.merge(%{
        kind: movement.type,
        amount: movement.amount,
        reason: movement.reason,
        insertedAt: movement.inserted_at
      })

    %{type: "memberMovements", id: movement.public_id, attributes: attributes}
  end

  defp program(program, partner_names) do
    %{
      partnerName: Map.fetch!(partner_names, program.partner_id),
      programName: program.name,
      currency: program.currency
    }
  end
end
