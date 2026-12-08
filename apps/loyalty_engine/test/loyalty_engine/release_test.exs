defmodule LoyaltyEngine.ReleaseTest do
  use LoyaltyEngine.DataCase, async: false

  @moduletag :integration

  import ExUnit.CaptureIO
  import LoyaltyEngine.PortDoubles, only: [stub_with_adapter: 1]

  alias LoyaltyEngine.Release

  setup do
    # A registered partner gets its webhook endpoint (step 8.7).
    LoyaltyEngine.DataCase.stub_webhooks()

    for store <- [
          LoyaltyEngine.Identity.Adapters.Ecto.UserStore,
          LoyaltyEngine.Partners.Adapters.Ecto.PartnerStore,
          LoyaltyEngine.Ledger.Adapters.Ecto.ProgramStore
        ],
        do: stub_with_adapter(store)

    :ok
  end

  test "[RM_7_13] the release commands print their errors and return them" do
    stderr =
      capture_io(:stderr, fn -> assert {:error, _message} = Release.create_user("nope") end)

    assert stderr =~ "Invalid user: email invalid_format"

    stderr =
      capture_io(:stderr, fn ->
        assert {:error, _message} = Release.create_partner("Acme", currency: "DEMO")
      end)

    assert stderr =~ "The currency is already used by another program"
  end
end
