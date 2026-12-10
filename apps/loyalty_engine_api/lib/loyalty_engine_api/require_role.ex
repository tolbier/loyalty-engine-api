defmodule LoyaltyEngineApi.RequireRole do
  @moduledoc """
  Lets only the users with a role through, such as a member to their own
  wallets (D67) or an operator to the operator's views (D49). It runs after
  `LoyaltyEngineApi.Auth`, which rejects requests without a user; any other
  user answers `403`.

  Its options are the `:role` and the `:code` and `:detail` of that error.
  """

  @behaviour Plug

  import Plug.Conn

  alias LoyaltyEngine.Identity
  alias LoyaltyEngine.Identity.User
  alias LoyaltyEngineApi.JsonApi.Error
  alias LoyaltyEngineApi.JsonApi.Response

  @type option :: {:role, User.role()} | {:code, String.t()} | {:detail, String.t()}

  @impl true
  @spec init([option()]) :: [option()]
  def init(opts), do: Keyword.validate!(opts, [:role, :code, :detail])

  @impl true
  @spec call(Plug.Conn.t(), [option()]) :: Plug.Conn.t()
  def call(conn, opts) do
    if Keyword.fetch!(opts, :role) in Identity.roles(conn.assigns.current_user) do
      conn
    else
      error = Error.new(403, Keyword.take(opts, [:code, :detail]))
      conn |> Response.send_errors(403, [error]) |> halt()
    end
  end
end
