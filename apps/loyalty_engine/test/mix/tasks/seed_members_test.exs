defmodule Mix.Tasks.LoyaltyEngine.SeedMembersTest do
  use LoyaltyEngine.DataCase, async: false

  @moduletag :integration

  import LoyaltyEngine.PortDoubles, only: [stub_with_adapter: 1]

  alias LoyaltyEngine.Ledger.Adapters.Ecto.WalletStore
  alias LoyaltyEngine.Members
  alias LoyaltyEngine.Members.Adapters.Ecto.MemberStore
  alias LoyaltyEngine.Partners
  alias LoyaltyEngine.Partners.Adapters.Ecto.PartnerStore
  alias Mix.Tasks.LoyaltyEngine.SeedMembers

  setup do
    stub_with_adapter(MemberStore)
    stub_with_adapter(WalletStore)
    stub_with_adapter(PartnerStore)
    Mix.shell(Mix.Shell.Process)
    on_exit(fn -> Mix.shell(Mix.Shell.IO) end)
  end

  test "[RM_7_12] reports the usage for an invalid count" do
    for args <- [["--count", "0"], ["--count", "x"], ["extra"]] do
      assert_raise Mix.Error, ~r/Usage: mix loyalty_engine.seed_members/, fn ->
        SeedMembers.run(args)
      end
    end
  end

  test "[RM_7_7] seeds fake customers of the demo partner and creates only the missing ones again" do
    SeedMembers.run(["--count", "3"])

    assert_received {:mix_shell, :info, ["Created 3 fake members; 0 already existed"]}

    assert {:ok, %{entries: members, total: 3}} =
             Members.list_members(Partners.demo_partner_id(), %{})

    assert Enum.map(members, & &1.member.email) ==
             ~w(member-001@example.com member-002@example.com member-003@example.com)

    assert Enum.map(members, & &1.customer_reference) == ~w(fake-001 fake-002 fake-003)

    SeedMembers.run(["--count", "5"])

    assert_received {:mix_shell, :info, ["Created 2 fake members; 3 already existed"]}
  end
end
