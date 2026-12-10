defmodule LoyaltyEngine.Members.Ports.MemberDirectory do
  @moduledoc """
  Outbound port of the client that reads a partner's members: it lists and
  fetches the partner's enrolments, each with its member (D46).
  """

  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Members.Enrolment

  @typedoc "A module that implements this port."
  @type t :: module()

  @doc """
  Returns the partner's enrolments of a page, with their members, in a stable
  order by enrolment, and the total number of the partner's enrolments.
  """
  @callback list_enrolments(partner_id :: Ecto.UUID.t(), Page.t()) :: Page.result(Enrolment.t())

  @doc """
  Returns the partner's enrolment of the member with the public id, with its
  member, or `{:error, :not_found}` when the partner did not enrol them.
  """
  @callback fetch_enrolment(partner_id :: Ecto.UUID.t(), member_id :: Ecto.UUID.t()) ::
              {:ok, Enrolment.t()} | {:error, :not_found}

  @doc """
  Returns the partner's enrolment with the customer reference, with its
  member, or `{:error, :not_found}` when the partner has no such customer.
  """
  @callback fetch_enrolment_by_reference(partner_id :: Ecto.UUID.t(), reference :: String.t()) ::
              {:ok, Enrolment.t()} | {:error, :not_found}

  @doc """
  Returns the partner's enrolments of the members with the public ids, with
  their members, in the order of enrolment; members the partner did not enrol
  are left out.
  """
  @callback list_enrolments_of(partner_id :: Ecto.UUID.t(), member_ids :: [Ecto.UUID.t()]) ::
              [Enrolment.t()]
end
