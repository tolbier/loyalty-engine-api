defmodule LoyaltyEngineApi.RequireMember do
  @moduledoc """
  Lets only a member through to their own wallets and history (D67). It runs
  after `LoyaltyEngineApi.Auth`, which rejects requests without a user; any
  other user answers `403` `member_required`.
  """

  @behaviour Plug

  import Plug.Conn

  alias LoyaltyEngine.Identity
  alias LoyaltyEngineApi.JsonApi.Error
  alias LoyaltyEngineApi.JsonApi.Response

  @impl true
  @spec init(keyword()) :: keyword()
  def init(opts), do: opts

  @impl true
  @spec call(Plug.Conn.t(), keyword()) :: Plug.Conn.t()
  def call(conn, _opts) do
    if :member in Identity.roles(conn.assigns.current_user) do
      conn
    else
      error =
        Error.new(403,
          code: "member_required",
          detail: "only a member sees their own wallets and history"
        )

      conn |> Response.send_errors(403, [error]) |> halt()
    end
  end
end
