defmodule LoyaltyEngineApi.RequireOperator do
  @moduledoc """
  Lets only an operator through to the operator's views (D49). It runs after
  `LoyaltyEngineApi.Auth`, which rejects requests without a user; any other
  user answers `403` `operator_required`.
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
    if :operator in Identity.roles(conn.assigns.current_user) do
      conn
    else
      error =
        Error.new(403,
          code: "operator_required",
          detail: "only an operator sees every partner and member"
        )

      conn |> Response.send_errors(403, [error]) |> halt()
    end
  end
end
