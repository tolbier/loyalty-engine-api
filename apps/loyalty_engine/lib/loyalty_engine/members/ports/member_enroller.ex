defmodule LoyaltyEngine.Members.Ports.MemberEnroller do
  @moduledoc """
  Outbound port of the client that enrols a partner's customers: it links the
  global member with the customer's email, stores the enrolment, and
  changes its name. Each joins the caller's transaction.
  """

  alias LoyaltyEngine.Members.Enrolment
  alias LoyaltyEngine.Members.Member

  @typedoc "A module that implements this port."
  @type t :: module()

  @typedoc "Whether linking created the member or found an existing one."
  @type link :: :created | :existing

  @typedoc "Why an enrolment cannot be stored."
  @type error :: :customer_reference_taken | :already_enrolled

  @doc """
  Returns the member whose email matches, without regard to case, or creates
  one with it. Concurrent calls with the same email link the same member.
  """
  @callback link_member(email :: String.t()) :: {:ok, Member.t(), link()}

  @doc """
  Stores a valid enrolment changeset for the member, and returns the
  enrolment with its member. Returns `{:error, :customer_reference_taken}`
  when the partner already uses the reference, or
  `{:error, :already_enrolled}` when the partner already enrolled the member.
  """
  @callback enrol(Ecto.Changeset.t(), Member.t()) :: {:ok, Enrolment.t()} | {:error, error()}

  @doc "Stores a valid name changeset of an enrolment, and returns the enrolment."
  @callback rename(Ecto.Changeset.t()) :: {:ok, Enrolment.t()}
end
