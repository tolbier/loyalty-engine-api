defmodule LoyaltyEngine.Members.UseCases.EnrolMember do
  @moduledoc """
  Use case that enrols a partner's customer (D46). It validates the data with
  `Enrolment.enrolment_changeset/2` and, in one transaction, links the global
  member with the customer's email, opens the wallet of a new member through
  the `Ledger` facade, and stores the enrolment. After the commit it tells the
  customer, unless `notify: false`; a failed notice is only logged.
  """

  require Logger

  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.PublicId
  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Ledger
  alias LoyaltyEngine.Members.Enrolment
  alias LoyaltyEngine.Members.Ports.EnrolmentNotifier
  alias LoyaltyEngine.Members.Ports.MemberEnroller
  alias LoyaltyEngine.Partners

  @typedoc "Why an enrolment fails."
  @type error ::
          {:invalid, Enrolment.errors()}
          | MemberEnroller.error()
          | :partner_not_found
          | :wallet_exists

  @typedoc "Options of an enrolment."
  @type opts :: [notify: boolean()]

  @doc """
  Enrols the customer through the `member_enroller` configured for
  `LoyaltyEngine.Members`, and notifies them through its
  `enrolment_notifier`. Returns the enrolment with its member.
  """
  @spec call(term(), term(), opts()) :: {:ok, Enrolment.t()} | {:error, error()}
  def call(partner_id, attrs, opts \\ []) do
    with {:ok, partner} <- fetch_partner(partner_id),
         {:ok, enrolment} <- enrol(partner.public_id, attrs) do
      if Keyword.get(opts, :notify, true), do: notify(enrolment, partner.name)
      {:ok, enrolment}
    end
  end

  defp fetch_partner(partner_id) do
    with {:ok, uuid} <- PublicId.cast(partner_id),
         {:ok, partner} <- Partners.fetch_partner(uuid) do
      {:ok, partner}
    else
      {:error, :not_found} -> {:error, :partner_not_found}
    end
  end

  defp enrol(partner_id, attrs) do
    changeset = Enrolment.enrolment_changeset(partner_id, attrs)

    if changeset.valid? do
      Repo.transact(fn -> link_and_enrol(changeset) end)
    else
      {:error, {:invalid, Enrolment.error_codes(changeset)}}
    end
  end

  defp link_and_enrol(changeset) do
    email = Ecto.Changeset.fetch_field!(changeset, :email)

    with {:ok, member, link} <- member_enroller().link_member(email),
         :ok <- open_wallet(member, link) do
      member_enroller().enrol(changeset, member)
    end
  end

  defp open_wallet(member, :created) do
    with {:ok, _wallet} <- Ledger.open_wallet(member.public_id), do: :ok
  end

  defp open_wallet(_member, :existing), do: :ok

  defp notify(enrolment, partner_name) do
    case enrolment_notifier().notify(enrolment, partner_name) do
      :ok -> :ok
      {:error, reason} -> Logger.error("could not send an enrolment notice: #{inspect(reason)}")
    end
  end

  @spec member_enroller() :: MemberEnroller.t()
  defp member_enroller, do: Config.fetch!(LoyaltyEngine.Members, :member_enroller)

  @spec enrolment_notifier() :: EnrolmentNotifier.t()
  defp enrolment_notifier, do: Config.fetch!(LoyaltyEngine.Members, :enrolment_notifier)
end
