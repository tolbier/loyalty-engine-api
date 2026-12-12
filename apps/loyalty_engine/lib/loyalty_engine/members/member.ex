defmodule LoyaltyEngine.Members.Member do
  @moduledoc """
  A person who participates in the loyalty programmes, global to the platform
  (D42). It is the context's entity and its Ecto schema.

  `public_id` is the member's identity outside the `Members` context: other
  contexts, such as `Ledger`, and the API refer to the member by it. `id` is
  the internal database id, which never leaves this context. The `email`,
  unique without regard to case, is the one partners enrol the member with
  and links their enrolments; what each partner gave, including the name, is
  in its `Enrolment` (D46).
  """

  use Ecto.Schema

  @type t :: %__MODULE__{
          id: pos_integer() | nil,
          public_id: Ecto.UUID.t() | nil,
          email: String.t() | nil,
          enrolments: [LoyaltyEngine.Members.Enrolment.t()] | Ecto.Association.NotLoaded.t(),
          inserted_at: DateTime.t() | nil,
          updated_at: DateTime.t() | nil
        }

  @timestamps_opts [type: :utc_datetime_usec]

  @schema_prefix "members"
  schema "members" do
    field :public_id, Ecto.UUID, autogenerate: true
    field :email, :string
    has_many :enrolments, LoyaltyEngine.Members.Enrolment

    timestamps()
  end
end
