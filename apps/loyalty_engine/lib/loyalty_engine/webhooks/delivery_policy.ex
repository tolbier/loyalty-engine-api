defmodule LoyaltyEngine.Webhooks.DeliveryPolicy do
  @moduledoc """
  How the platform delivers a partner's webhooks (D62), part of the partners'
  contract and published to them (D71): how many attempts an event gets, the
  wait after each failed one, how long an attempt waits for an answer, and how
  far a delivery's timestamp may be from the partner's clock. The Oban worker,
  the HTTP client, and `Signature` apply these values, and the API publishes
  them, so they cannot drift apart.
  """

  # Seconds to wait after each failed attempt: 5 s, 5 min, 30 min, 2 h, 5 h,
  # 10 h, 10 h, 8 attempts in about 28 hours.
  @retry_delays_s [5, 300, 1_800, 7_200, 18_000, 36_000, 36_000]
  @response_timeout_s 10
  @signature_tolerance_s 300

  @typedoc "The values of the policy, as `policy/0` gives them."
  @type t :: %{
          max_attempts: pos_integer(),
          retry_delays_s: [pos_integer()],
          response_timeout_s: pos_integer(),
          signature_tolerance_s: pos_integer()
        }

  @doc "The policy's values."
  @spec policy() :: t()
  def policy do
    %{
      max_attempts: max_attempts(),
      retry_delays_s: @retry_delays_s,
      response_timeout_s: @response_timeout_s,
      signature_tolerance_s: @signature_tolerance_s
    }
  end

  @doc "The attempts an event gets: the first one and a retry per delay."
  @spec max_attempts() :: pos_integer()
  def max_attempts, do: length(@retry_delays_s) + 1

  @doc "The seconds to wait after the failed attempt of that number, from 1."
  @spec retry_delay_s(pos_integer()) :: pos_integer()
  def retry_delay_s(attempt),
    do: Enum.at(@retry_delays_s, attempt - 1, List.last(@retry_delays_s))

  @doc "How long an attempt waits for the partner's answer, in milliseconds."
  @spec response_timeout_ms() :: pos_integer()
  def response_timeout_ms, do: @response_timeout_s * 1_000

  @doc "How far a delivery's timestamp may be from the receiver's clock, in seconds."
  @spec signature_tolerance_s() :: pos_integer()
  def signature_tolerance_s, do: @signature_tolerance_s
end
