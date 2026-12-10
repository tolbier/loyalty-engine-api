defmodule LoyaltyEngine.Members.UseCases.RenameMember do
  @moduledoc """
  Use case that changes the name a partner gives its customer, with the rules
  of an enrolment's name (D68).
  """

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Members.Enrolment
  alias LoyaltyEngine.Members.Ports.MemberEnroller

  @doc "Renames the customer through the `member_enroller` configured for `LoyaltyEngine.Members`."
  @spec call(Enrolment.t(), term()) ::
          {:ok, Enrolment.t()} | {:error, {:invalid, Enrolment.errors()}}
  def call(%Enrolment{} = enrolment, name) do
    changeset = Enrolment.name_changeset(enrolment, name)

    if changeset.valid?,
      do: member_enroller().rename(changeset),
      else: {:error, {:invalid, Enrolment.error_codes(changeset)}}
  end

  @spec member_enroller() :: MemberEnroller.t()
  defp member_enroller, do: Config.fetch!(LoyaltyEngine.Members, :member_enroller)
end
