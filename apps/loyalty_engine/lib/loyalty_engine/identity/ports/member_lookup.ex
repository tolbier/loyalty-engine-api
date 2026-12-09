defmodule LoyaltyEngine.Identity.Ports.MemberLookup do
  @moduledoc """
  Outbound port that finds the member of an email (D67), so a member can sign
  in and their user be linked to them. A bridge implements it with the
  `Members` facade, which `Identity` does not depend on.
  """

  @typedoc "A module that implements this port."
  @type t :: module()

  @typedoc "A member: their public id and the email they were enrolled with."
  @type member :: %{id: Ecto.UUID.t(), email: String.t()}

  @doc "The member with the email, without regard to case."
  @callback fetch_member_by_email(String.t()) :: {:ok, member()} | {:error, :not_found}
end
