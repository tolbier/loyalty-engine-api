defmodule LoyaltyEngine.AccountsTest do
  use LoyaltyEngine.DataCase, async: true

  @moduletag :integration

  import Mox

  alias LoyaltyEngine.Accounts
  alias LoyaltyEngine.Accounts.Member
  alias LoyaltyEngine.Accounts.MemberRegistrarMock
  alias LoyaltyEngine.Loyalty.Wallet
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
end
