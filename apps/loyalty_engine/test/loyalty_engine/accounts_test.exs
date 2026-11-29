defmodule LoyaltyEngine.AccountsTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  import Mox

  alias LoyaltyEngine.Accounts
  alias LoyaltyEngine.Accounts.Member
  alias LoyaltyEngine.Accounts.MemberFetcherMock
  alias LoyaltyEngine.Accounts.MemberListerMock
  alias LoyaltyEngine.Accounts.MemberRegistrarMock
  alias LoyaltyEngine.Infrastructure.Page
  alias LoyaltyEngine.Loyalty.Wallet
  alias LoyaltyEngine.Loyalty.WalletFetcherMock
  alias LoyaltyEngine.Loyalty.WalletOpenerMock

  setup :verify_on_exit!

  @member %Member{
    id: 7,
    public_id: "6f1d5c7a-8f0c-4a7b-9d3e-0a1b2c3d4e5f",
    name: "Ada Lovelace",
    email: "ada@example.com"
  }
  @wallet %Wallet{public_id: "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5", balance: 0}

  test "[RM_5_2] registers a valid member and opens their wallet inside one transaction" do
    expect(MemberRegistrarMock, :register, fn %Ecto.Changeset{
                                                changes: %{
                                                  name: "Ada Lovelace",
                                                  email: "ada@example.com"
                                                }
                                              } ->
      {:ok, @member}
    end)

    expect(WalletOpenerMock, :open, fn 7 -> {:ok, @wallet} end)

    assert Accounts.register(%{name: " Ada Lovelace ", email: "ada@example.com"}) ==
             {:ok, %{member: @member, wallet: @wallet}}
  end

  test "[RM_5_2] returns validation errors without starting a transaction" do
    assert Accounts.register(%{name: "", email: "ada"}) ==
             {:error, {:invalid, %{name: :required, email: :invalid_format}}}
  end

  test "[RM_5_2] returns the store error for an email already taken, without opening a wallet" do
    expect(MemberRegistrarMock, :register, fn _registration -> {:error, :email_taken} end)

    assert Accounts.register(%{name: "Ada", email: "ada@example.com"}) == {:error, :email_taken}
  end

  test "[RM_5_3] lists members of the requested page" do
    expect(MemberListerMock, :list, fn %Page{number: 2, size: 5} ->
      %{entries: [@member], total: 6}
    end)

    assert Accounts.list_members(%{number: 2, size: 5}) ==
             {:ok, %{entries: [@member], total: 6, page: %Page{number: 2, size: 5}}}
  end

  test "[RM_5_3] rejects an invalid page without reading members" do
    assert Accounts.list_members(%{size: 101}) == {:error, :invalid_page}
  end

  test "[RM_5_3] fetches a member by public id" do
    expect(MemberFetcherMock, :fetch, fn public_id when public_id == @member.public_id ->
      {:ok, @member}
    end)

    assert Accounts.fetch_member(@member.public_id) == {:ok, @member}
  end

  test "[RM_5_3] returns not found for an unknown member" do
    expect(MemberFetcherMock, :fetch, fn _public_id -> {:error, :not_found} end)

    assert Accounts.fetch_member(Ecto.UUID.generate()) == {:error, :not_found}
  end

  test "[RM_5_3] returns not found for an id that is not a UUID, without reading members" do
    assert Accounts.fetch_member("42") == {:error, :not_found}
  end

  test "[RM_5_3] fetches the wallet of a member through the loyalty context" do
    expect(MemberFetcherMock, :fetch, fn _public_id -> {:ok, @member} end)
    expect(WalletFetcherMock, :fetch_by_member, fn 7 -> {:ok, @wallet} end)

    assert Accounts.fetch_member_wallet(@member.public_id) == {:ok, @wallet}
  end

  test "[RM_5_3] returns not found for the wallet of an unknown member" do
    expect(MemberFetcherMock, :fetch, fn _public_id -> {:error, :not_found} end)

    assert Accounts.fetch_member_wallet(Ecto.UUID.generate()) == {:error, :not_found}
  end
end
