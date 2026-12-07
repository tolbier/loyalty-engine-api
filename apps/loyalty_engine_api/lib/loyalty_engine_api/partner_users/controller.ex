defmodule LoyaltyEngineApi.PartnerUsers.Controller do
  @moduledoc """
  Invites a colleague to the current partner (D59): a user of the partner, or
  an operator who acts for it (D52), registers them as a user of the partner,
  who is emailed an invitation to sign in. It runs after
  `LoyaltyEngineApi.Auth`, which admits a user's session or personal token
  and not an API key. A user of no partner, or of another, answers `403`.
  """

  use LoyaltyEngineApi, :controller
  use OpenApiSpex.ControllerSpecs

  alias LoyaltyEngine.Partners
  alias LoyaltyEngineApi.AuditTrail
  alias LoyaltyEngineApi.JsonApi.Document
  alias LoyaltyEngineApi.JsonApi.Error
  alias LoyaltyEngineApi.JsonApi.OpenApiSchema
  alias LoyaltyEngineApi.JsonApi.Query
  alias LoyaltyEngineApi.JsonApi.Response
  alias LoyaltyEngineApi.Users.JSON
  alias LoyaltyEngineApi.Users.OpenApi

  tags(["Users"])

  operation(:create,
    operation_id: "inviteUser",
    summary: "Invite a colleague to the partner",
    description: """
    Registers a user of the partner with the email, who is emailed a link to
    sign in, and records the invitation in the audit log.
    """,
    parameters: [OpenApiSchema.partner_parameter(), OpenApiSchema.csrf_token_parameter()],
    security: OpenApiSchema.security(),
    request_body:
      {"A users document", OpenApiSchema.media_type(), OpenApi.UserInvitation, required: true},
    responses:
      [{201, OpenApiSchema.response("The invited user", OpenApi.InvitedUserDocument)}] ++
        OpenApiSchema.errors([400, 401, 403, 404, 406, 409, 415, 422])
  )

  @spec create(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def create(conn, params) do
    with :ok <- Query.none(conn.query_params),
         {:ok, attributes} <- Document.attributes(params, "users"),
         {:ok, user} <- invite(conn, attributes["email"]) do
      Response.send_document(conn, 201, JSON.invited(user))
    else
      error -> send_error(conn, error)
    end
  end

  defp invite(conn, email) do
    AuditTrail.record_with(
      conn,
      :user_invited,
      fn ->
        Partners.invite_user(conn.assigns.current_user, conn.assigns.partner_id, %{email: email})
      end,
      &{{:user, &1.public_id}, %{email: &1.email}}
    )
  end

  defp send_error(conn, {:error, {:invalid, errors}}) do
    errors =
      for {field, code} <- errors,
          do: Error.invalid_attribute(to_string(field), code, detail(field, code))

    Response.send_errors(conn, 422, errors)
  end

  defp send_error(conn, {:error, :email_taken}) do
    error = Error.invalid_attribute("email", "taken", "email is already used")
    Response.send_errors(conn, 422, [error])
  end

  defp send_error(conn, {:error, :not_allowed}) do
    error =
      Error.new(403,
        code: "partner_user_required",
        detail: "only a user of the partner, or an operator, invites its users"
      )

    Response.send_errors(conn, 403, [error])
  end

  defp send_error(conn, {:error, :conflict}),
    do: Response.send_errors(conn, 409, [Error.new(409, detail: "the type must be users")])

  defp send_error(conn, {:error, :client_generated_id}),
    do: Response.send_errors(conn, 400, [Error.new(400)])

  defp send_error(conn, {:error, :partner_not_found}),
    do: Response.send_common_error(conn, :not_found)

  defp send_error(conn, {:error, reason}) when reason in [:bad_request, :not_found],
    do: Response.send_common_error(conn, reason)

  defp detail(field, :required), do: "#{field} is required"
  defp detail(field, :invalid_format), do: "#{field} has an invalid format"
end
