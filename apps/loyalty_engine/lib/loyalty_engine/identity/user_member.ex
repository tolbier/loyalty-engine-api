defmodule LoyaltyEngine.Identity.UserMember do
  @moduledoc """
  A user's link to a member of the `Members` context, by the member's public
  id (D67). A user may be several members; a member may be linked to
  several users.
  """

  use Ecto.Schema

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          user_id: pos_integer() | nil,
          member_id: Ecto.UUID.t() | nil,
          inserted_at: DateTime.t() | nil
        }

  @timestamps_opts [type: :utc_datetime_usec, updated_at: false]

  @schema_prefix "identity"
  schema "user_members" do
    field :member_id, Ecto.UUID
    belongs_to :user, LoyaltyEngine.Identity.User

    timestamps()
  end
end
