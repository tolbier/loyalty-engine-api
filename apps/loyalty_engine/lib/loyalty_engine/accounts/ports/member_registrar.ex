defmodule LoyaltyEngine.Accounts.Ports.MemberRegistrar do
  @moduledoc "Outbound port that registers new members."

  alias LoyaltyEngine.Accounts.Member

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Creates a member from a valid registration changeset. Returns `{:error, :email_taken}` when another member has
  the same email, without regard to case. It joins the caller's transaction
  when there is one.
  """
  @callback register(Ecto.Changeset.t()) :: {:ok, Member.t()} | {:error, :email_taken}
end
