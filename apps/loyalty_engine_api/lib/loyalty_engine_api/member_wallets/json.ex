defmodule LoyaltyEngineApi.MemberWallets.JSON do
  @moduledoc """
  Renders a member's own balances as `memberAccounts` and their movements as
  `memberMovements` (D67): each names its partner, program, and currency, and
  nothing a partner keeps for itself, such as its references, who recorded a
  movement, or the other accounts of its entries.
  """

  use LoyaltyEngineApi, :verified_routes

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
  and the total. The amount of each is the sum of its entries in the
  accounts of the given members.
  """
  @spec movements(
          %{entries: [map()], total: non_neg_integer(), page: Pagination.page()},
          [String.t()],
          partner_names()
        ) :: map()
  def movements(%{entries: transactions, total: total, page: page}, member_ids, partner_names) do
    %{
      data: Enum.map(transactions, &movement(&1, member_ids, partner_names)),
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

  defp movement(transaction, member_ids, partner_names) do
    own =
      for %{account: %{wallet: %{member_id: member_id}}} = entry <- transaction.entries,
          member_id in member_ids,
          do: entry

    attributes =
      own
      |> hd()
      |> then(& &1.account.program)
      |> program(partner_names)
      |> Map.merge(%{
        kind: transaction.type,
        amount: own |> Enum.map(& &1.amount) |> Enum.sum(),
        reason: transaction.reason,
        insertedAt: transaction.inserted_at
      })

    %{type: "memberMovements", id: transaction.public_id, attributes: attributes}
  end

  defp program(program, partner_names) do
    %{
      partnerName: Map.fetch!(partner_names, program.partner_id),
      programName: program.name,
      currency: program.currency
    }
  end
end
