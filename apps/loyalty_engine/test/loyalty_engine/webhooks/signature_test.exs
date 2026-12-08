defmodule LoyaltyEngine.Webhooks.SignatureTest do
  use ExUnit.Case, async: true

  @moduletag :unit

  alias LoyaltyEngine.Webhooks.Signature

  test "[RM_8_2] signs as the Standard Webhooks specification's example" do
    assert Signature.sign(
             "whsec_MfKQ9r8GKYqrTwjUPD8ILPZIo2LaLaSw",
             "msg_p5jXN8AQM9LWM0D4loKWxJek",
             1_614_265_330,
             ~s({"test": 2432232314})
           ) == "v1,g0hM9SsE+OTPJTGt/tmIKtSyZlE3uFJELVlNIOLJ1OE="
  end

  test "[RM_8_2] identifies, dates, and signs a delivery in its headers" do
    secret = "whsec_" <> Base.encode64(:binary.copy(<<1>>, 32))

    assert Signature.headers(secret, "evt_1", 1_700_000_000, "{}") == [
             {"webhook-id", "evt_1"},
             {"webhook-timestamp", "1700000000"},
             {"webhook-signature", Signature.sign(secret, "evt_1", 1_700_000_000, "{}")}
           ]
  end
end
