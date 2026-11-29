defmodule LoyaltyEngine.Accounts.Ports.MemberFetcher do
  @moduledoc "Outbound port that fetches a member by public id."

  alias LoyaltyEngine.Accounts.Member

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc "Returns the member with the public id, or `{:error, :not_found}`."
  @callback fetch(Ecto.UUID.t()) :: {:ok, Member.t()} | {:error, :not_found}
end
