defmodule LoyaltyEngine.Bridges.MemberIdentities do
  @moduledoc """
  Implements the identity's `MemberLookup` port with the members' facade
  (D67), so `Identity` finds the member of an email without depending on
  `Members`, which depends on it through `Partners`.
  """

  @behaviour LoyaltyEngine.Identity.Ports.MemberLookup

  alias LoyaltyEngine.Identity.Ports.MemberLookup
  alias LoyaltyEngine.Members
  alias LoyaltyEngine.Members.Member

  @impl true
  @spec fetch_member_by_email(String.t()) :: {:ok, MemberLookup.member()} | {:error, :not_found}
  def fetch_member_by_email(email) do
    with {:ok, %Member{public_id: id, email: email}} <- Members.fetch_member_by_email(email),
         do: {:ok, %{id: id, email: email}}
  end
end
