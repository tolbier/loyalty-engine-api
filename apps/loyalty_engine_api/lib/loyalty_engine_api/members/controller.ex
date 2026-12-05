defmodule LoyaltyEngineApi.Members.Controller do
  @moduledoc """
  Members endpoints. They parse the request with `Members.Params`, call the
  `LoyaltyEngine.Members` facade, and render the result as a JSON:API document
  or error (D17, D18). The documents include the members' wallets, which come
  from `LoyaltyEngine.Ledger.list_wallets_by_members/2` with one lookup per
  request.
  """

  use LoyaltyEngineApi, :controller
  use OpenApiSpex.ControllerSpecs

  alias LoyaltyEngine.Ledger
  alias LoyaltyEngine.Members
  alias LoyaltyEngineApi.JsonApi.Error
  alias LoyaltyEngineApi.JsonApi.OpenApiSchema
  alias LoyaltyEngineApi.JsonApi.Query
  alias LoyaltyEngineApi.JsonApi.Response
  alias LoyaltyEngineApi.Members.JSON
  alias LoyaltyEngineApi.Members.OpenApi
  alias LoyaltyEngineApi.Members.Params

  tags(["Members"])

  operation(:create,
    operation_id: "registerMember",
    summary: "Register a member",
    description: "Registers a member and opens their wallet. `Location` has the member's path.",
    request_body:
      {"A members document", OpenApiSchema.media_type(), OpenApi.Registration, required: true},
    responses:
      [{201, OpenApiSchema.response("The member and their new wallet", OpenApi.MemberDocument)}] ++
        OpenApiSchema.errors([400, 403, 406, 409, 415, 422, 500])
  )

  operation(:index,
    operation_id: "listMembers",
    summary: "List members",
    parameters: OpenApiSchema.page_parameters(),
    responses:
      [{200, OpenApiSchema.response("A page of members", OpenApi.MemberCollection)}] ++
        OpenApiSchema.errors([400, 406])
  )

  operation(:show,
    operation_id: "fetchMember",
    summary: "Fetch a member",
    parameters: [OpenApiSchema.id_parameter(:id, "Public id of the member")],
    responses:
      [
        {200,
         OpenApiSchema.response("The member, their wallets, and accounts", OpenApi.MemberDocument)}
      ] ++
        OpenApiSchema.errors([400, 404, 406])
  )

  @spec create(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def create(conn, params) do
    with :ok <- Query.none(conn.query_params),
         {:ok, attrs} <- Params.creation(params),
         {:ok, %{member: member, wallet: wallet}} <- Members.register(attrs) do
      conn
      |> put_resp_header("location", JSON.path(member.public_id))
      |> Response.send_document(201, JSON.show(member, [wallet]))
    else
      error -> send_error(conn, error)
    end
  end

  @spec index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def index(conn, _params) do
    with {:ok, page} <- Query.page(conn.query_params),
         {:ok, listing} <- Members.list_members(page) do
      member_ids = Enum.map(listing.entries, & &1.public_id)
      wallets = Ledger.list_wallets_by_members(conn.assigns.partner_id, member_ids)
      Response.send_document(conn, 200, JSON.index(listing, wallets))
    else
      error -> send_error(conn, error)
    end
  end

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, %{"id" => id}) do
    with :ok <- Query.none(conn.query_params),
         {:ok, member} <- Members.fetch_member(id) do
      member_id = member.public_id

      %{^member_id => wallets} =
        Ledger.list_wallets_by_members(conn.assigns.partner_id, [member_id])

      Response.send_document(conn, 200, JSON.show(member, wallets))
    else
      error -> send_error(conn, error)
    end
  end

  defp send_error(conn, {:error, {:invalid, errors}}) do
    errors =
      for {field, code} <- errors,
          do: Error.invalid_attribute(field, code, invalid_detail(field, code))

    Response.send_errors(conn, 422, errors)
  end

  defp send_error(conn, {:error, :email_taken}) do
    error = Error.invalid_attribute("email", "taken", "email is already used by another member")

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

  defp send_error(conn, {:error, reason})
       when reason in [:bad_request, :invalid_page, :not_found],
       do: Response.send_common_error(conn, reason)

  # A new member cannot already have a wallet, so this is an internal error.
  defp send_error(conn, {:error, :wallet_exists}),
    do: Response.send_errors(conn, 500, [Error.new(500)])

  defp invalid_detail(field, :required), do: "#{field} is required"
  defp invalid_detail(:name, :too_long), do: "name is longer than 100 characters"
  defp invalid_detail(field, :invalid_format), do: "#{field} has an invalid format"
end
