defmodule LoyaltyEngine.Members do
  @moduledoc """
  Public facade of the members context, which owns the global members and the
  partners' enrolments of them (D46). Every operation acts for one partner,
  which sees its members only through its enrolments. Enrolling a new member
  also opens their wallet in the `Ledger` context.
  """

  # Members opens wallets through the Ledger facade and reads the partner's
  # name from Partners; neither calls back.
  use Boundary,
    deps: [LoyaltyEngine.Infrastructure, LoyaltyEngine.Ledger, LoyaltyEngine.Partners],
    exports: [Member, Enrolment]

  alias LoyaltyEngine.Members.Enrolment
  alias LoyaltyEngine.Members.UseCases.EnrolMember
  alias LoyaltyEngine.Members.UseCases.FetchMember
  alias LoyaltyEngine.Members.UseCases.ListMembers

  @typedoc "The public id of the partner an operation acts for."
  @type partner_id :: Ecto.UUID.t()

  @doc """
  Enrols a partner's customer, linked to the global member with the same
  email, which is created with their wallet when there is none. The customer
  gets a notice by email unless `notify: false`.

  Returns the enrolment with its member, `{:error, {:invalid, errors}}` with
  one error code per invalid field, `{:error, :customer_reference_taken}`,
  `{:error, :already_enrolled}` when the partner already enrolled the member,
  or `{:error, :partner_not_found}`.
  """
  @spec enrol(partner_id(), term(), EnrolMember.opts()) ::
          {:ok, Enrolment.t()} | {:error, EnrolMember.error()}
  defdelegate enrol(partner_id, attrs, opts \\ []), to: EnrolMember, as: :call

  @doc """
  Lists the partner's enrolments one page at a time, in a stable order by
  enrolment. The page has optional `:number` and `:size` values (D18);
  invalid ones return `{:error, :invalid_page}`.
  """
  @spec list_members(partner_id(), term()) ::
          {:ok, ListMembers.listing()} | {:error, :invalid_page}
  defdelegate list_members(partner_id, page_attrs), to: ListMembers, as: :call

  @doc """
  Fetches the partner's enrolment of the member with the public id, or
  returns `{:error, :not_found}` when the partner did not enrol them.
  """
  @spec fetch_member(partner_id(), term()) :: {:ok, Enrolment.t()} | {:error, :not_found}
  defdelegate fetch_member(partner_id, member_id), to: FetchMember, as: :call
end
