defmodule LoyaltyEngine.Accounts.UseCases.RegisterMember do
  @moduledoc """
  Use case that registers a member with their wallet. It validates the data with
  `Member.registration_changeset/1` and,
  in one transaction, creates the member and opens their wallet through the
  `Loyalty` facade, so either both exist afterwards or neither does.
  """

  alias LoyaltyEngine.Accounts.Member
  alias LoyaltyEngine.Accounts.Ports.MemberRegistrar
  alias LoyaltyEngine.Infrastructure.Config
  alias LoyaltyEngine.Infrastructure.Repo
  alias LoyaltyEngine.Loyalty
  alias LoyaltyEngine.Loyalty.Wallet

  @typedoc "A registered member and their wallet."
  @type registered :: %{member: Member.t(), wallet: Wallet.t()}

  @typedoc "Why a registration fails."
  @type error :: {:invalid, Member.errors()} | :email_taken | :wallet_exists

  @doc """
  Registers a member through the `member_registrar` configured for
  `LoyaltyEngine.Accounts`. The use case opens the transaction with
  `Repo.transact/1`, which rolls back when either step returns an error.
  """
  @spec call(term()) :: {:ok, registered()} | {:error, error()}
  def call(attrs) do
    changeset = Member.registration_changeset(attrs)

    if changeset.valid? do
      Repo.transact(fn -> create_member_with_wallet(changeset) end)
    else
      {:error, {:invalid, Member.error_codes(changeset)}}
    end
  end

  defp create_member_with_wallet(changeset) do
    with {:ok, member} <- member_registrar().register(changeset),
         {:ok, wallet} <- Loyalty.open_wallet(member.public_id) do
      {:ok, %{member: member, wallet: wallet}}
    end
  end

  @spec member_registrar() :: MemberRegistrar.t()
  defp member_registrar, do: Config.fetch!(LoyaltyEngine.Accounts, :member_registrar)
end
