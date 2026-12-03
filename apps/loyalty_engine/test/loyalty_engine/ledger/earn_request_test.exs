defmodule LoyaltyEngine.Ledger.EarnRequestTest do
  use ExUnit.Case, async: true

  @moduletag :unit

  alias LoyaltyEngine.Ledger.EarnRequest

  @wallet_id "0b9e2d4c-1a2b-4c3d-8e9f-a0b1c2d3e4f5"

  defp attrs(overrides \\ %{}) do
    Map.merge(
      %{wallet_id: @wallet_id, currency: "DEMO", amount: 100, idempotency_key: "order-42"},
      overrides
    )
  end

  test "[RM_6_8] validates an earn request and fingerprints it with SHA-256" do
    assert {:ok, %EarnRequest{amount: 100, currency: "DEMO", request_fingerprint: fingerprint}} =
             EarnRequest.validate(attrs(%{external_reference: "receipt-7"}))

    assert byte_size(fingerprint) == 32
  end

  test "[RM_6_8] gives the same request the same fingerprint, whatever the key" do
    {:ok, first} = EarnRequest.validate(attrs())
    {:ok, retry} = EarnRequest.validate(attrs(%{idempotency_key: "other"}))

    assert first.request_fingerprint == retry.request_fingerprint
  end

  test "[RM_6_8] gives a different fingerprint to a request with any other parameter" do
    {:ok, original} = EarnRequest.validate(attrs())

    for change <- [
          %{amount: 101},
          %{currency: "ACME"},
          %{wallet_id: "7a2e6d8b-9f1d-4b8c-8e4f-1b2c3d4e5f60"},
          %{external_reference: "receipt-7"}
        ] do
      {:ok, other} = EarnRequest.validate(attrs(change))
      refute other.request_fingerprint == original.request_fingerprint, inspect(change)
    end
  end

  test "[RM_6_8] requires the wallet, the currency, the amount, and the idempotency key" do
    assert EarnRequest.validate(%{}) ==
             {:error,
              %{
                wallet_id: :required,
                currency: :required,
                amount: :required,
                idempotency_key: :required
              }}
  end

  test "[RM_6_8] rejects an amount that is not a positive integer" do
    for {amount, code} <- [{0, :not_positive}, {-5, :not_positive}, {1.5, :invalid_format}] do
      assert EarnRequest.validate(attrs(%{amount: amount})) == {:error, %{amount: code}}
    end
  end

  test "[RM_6_8] rejects an invalid idempotency key or a too long external reference" do
    assert EarnRequest.validate(attrs(%{idempotency_key: "clé"})) ==
             {:error, %{idempotency_key: :invalid_format}}

    assert EarnRequest.validate(attrs(%{external_reference: String.duplicate("r", 256)})) ==
             {:error, %{external_reference: :too_long}}
  end
end
