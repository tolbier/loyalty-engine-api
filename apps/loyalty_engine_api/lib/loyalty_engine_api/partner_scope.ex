defmodule LoyaltyEngineApi.PartnerScope do
  @moduledoc """
  Assigns `:partner_id`, the partner whose programs a request reaches (D45):
  the partner of an API key (D47) or of a signed-in partner user, or the demo
  partner for a user of no partner, such as an operator, who sees every
  partner in the operator's views (D49) and acts for the demo partner here
  until the web client lets them choose one. It runs after `LoyaltyEngineApi.Auth`,
  which requires credentials since step 7.9 (D48).
  """

  @behaviour Plug

  import Plug.Conn

  alias LoyaltyEngine.Partners

  @impl true
  @spec init(keyword()) :: keyword()
  def init(opts), do: opts

  @impl true
  @spec call(Plug.Conn.t(), keyword()) :: Plug.Conn.t()
  def call(conn, _opts) do
    acting = conn.assigns[:current_api_key] || conn.assigns[:current_user]
    assign(conn, :partner_id, partner_id(acting))
  end

  defp partner_id(%{partner_id: partner_id}) when is_binary(partner_id), do: partner_id
  defp partner_id(%{partner_id: nil}), do: Partners.demo_partner_id()
end
