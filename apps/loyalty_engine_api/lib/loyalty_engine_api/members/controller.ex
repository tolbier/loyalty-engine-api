defmodule LoyaltyEngineApi.Members.Controller do
  @moduledoc """
  Members endpoints. They parse the request with `Members.Params`, call the
  `LoyaltyEngine.Accounts` facade, and render the result as a JSON:API document
  or error (D17, D18).
  """

  use LoyaltyEngineApi, :controller

  alias LoyaltyEngine.Accounts
  alias LoyaltyEngineApi.JsonApi.ContentType
  alias LoyaltyEngineApi.JsonApi.Error
  alias LoyaltyEngineApi.JsonApi.Response
  alias LoyaltyEngineApi.Members.JSON
  alias LoyaltyEngineApi.Members.Params
  alias LoyaltyEngineApi.Members.WalletJSON

  plug ContentType when action == :create

  @spec create(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def create(conn, params) do
    with :ok <- Params.no_query(conn.query_params),
         {:ok, attrs} <- Params.creation(params),
         {:ok, %{member: member}} <- Accounts.register(attrs) do
      conn
      |> put_resp_header("location", JSON.path(member.public_id))
      |> Response.send_document(201, JSON.show(member))
    else
      error -> send_error(conn, error)
    end
  end

  @spec index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def index(conn, _params) do
    with {:ok, page} <- Params.page(conn.query_params),
         {:ok, listing} <- Accounts.list_members(page) do
      Response.send_document(conn, 200, JSON.index(listing))
    else
      error -> send_error(conn, error)
    end
  end

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, %{"id" => id}) do
    with :ok <- Params.no_query(conn.query_params),
         {:ok, member} <- Accounts.fetch_member(id) do
      Response.send_document(conn, 200, JSON.show(member))
    else
      error -> send_error(conn, error)
    end
  end

  @spec wallet(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def wallet(conn, %{"id" => id}) do
    with :ok <- Params.no_query(conn.query_params),
         {:ok, wallet} <- Accounts.fetch_member_wallet(id) do
      Response.send_document(conn, 200, WalletJSON.show(wallet, id))
    else
      error -> send_error(conn, error)
    end
  end

  defp send_error(conn, {:error, {:invalid, errors}}) do
    errors =
      for {field, code} <- errors do
        Error.new(422,
          code: Atom.to_string(code),
          title: "Invalid attribute",
          detail: invalid_detail(field, code),
          pointer: "/data/attributes/#{field}"
        )
      end

    Response.send_errors(conn, 422, errors)
  end

  defp send_error(conn, {:error, :email_taken}) do
    error =
      Error.new(422,
        code: "taken",
        title: "Invalid attribute",
        detail: "email is already used by another member",
        pointer: "/data/attributes/email"
      )

    Response.send_errors(conn, 422, [error])
  end

  defp send_error(conn, {:error, :client_generated_id}) do
    error =
      Error.new(403,
        code: "client_generated_id",
        detail: "the server generates member ids"
      )

    Response.send_errors(conn, 403, [error])
  end

  defp send_error(conn, {:error, :conflict}),
    do: Response.send_errors(conn, 409, [Error.new(409, detail: "the type must be members")])

  defp send_error(conn, {:error, reason}) when reason in [:bad_request, :invalid_page],
    do: Response.send_errors(conn, 400, [Error.new(400)])

  defp send_error(conn, {:error, :not_found}),
    do: Response.send_errors(conn, 404, [Error.new(404)])

  # A new member cannot already have a wallet, so this is an internal error.
  defp send_error(conn, {:error, :wallet_exists}),
    do: Response.send_errors(conn, 500, [Error.new(500)])

  defp invalid_detail(field, :required), do: "#{field} is required"
  defp invalid_detail(:name, :too_long), do: "name is longer than 100 characters"
  defp invalid_detail(field, :invalid_format), do: "#{field} has an invalid format"
end
