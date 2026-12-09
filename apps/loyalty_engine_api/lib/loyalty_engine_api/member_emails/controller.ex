defmodule LoyaltyEngineApi.MemberEmails.Controller do
  @moduledoc """
  A member's other emails (D67): a signed-in member asks for a link to verify
  another email, rate limited by `Sessions.Throttle` as sign-in links are,
  and the link's token, without a session, verifies it, which links the user
  to the member enrolled with that email. Members are linked, not merged.
  """

  use LoyaltyEngineApi, :controller
  use OpenApiSpex.ControllerSpecs

  alias LoyaltyEngine.Identity
  alias LoyaltyEngineApi.JsonApi.Document
  alias LoyaltyEngineApi.JsonApi.Error
  alias LoyaltyEngineApi.JsonApi.OpenApiSchema
  alias LoyaltyEngineApi.JsonApi.Query
  alias LoyaltyEngineApi.JsonApi.Response
  alias LoyaltyEngineApi.MemberEmails.OpenApi
  alias LoyaltyEngineApi.Sessions.Throttle

  @accepted "A link to verify the email was sent to it."

  tags(["Members' own wallets"])

  operation(:create,
    operation_id: "addOwnEmail",
    summary: "Add another email of the member",
    description: """
    Emails a link to the web client's email verification page, with a token
    valid once for 15 minutes. Verifying it links the user to the member
    enrolled with that email, if any; the answer is the same either way. At
    most 5 requests per hour for an email and 20 from an address; `429` says
    in `Retry-After` how many seconds to wait.
    """,
    parameters: [OpenApiSchema.csrf_token_parameter()],
    request_body:
      {"An emails document", OpenApiSchema.media_type(), OpenApi.EmailRequest, required: true},
    security: OpenApiSchema.security(),
    responses:
      [{202, OpenApiSchema.response("The request was accepted", OpenApi.EmailAccepted)}] ++
        OpenApiSchema.errors([400, 401, 403, 406, 409, 415, 422, 429])
  )

  operation(:verify,
    operation_id: "verifyEmail",
    summary: "Verify an email with the token of its link",
    description: """
    Links the user who added the email to the member enrolled with it, if
    any. Members, wallets, and their history are not merged; the member's
    wallets appear in the user's own balances and movements.
    """,
    request_body:
      {"An emailVerifications document", OpenApiSchema.media_type(), OpenApi.VerificationRequest,
       required: true},
    responses:
      [{204, "The email was verified"}] ++ OpenApiSchema.errors([400, 401, 406, 409, 415])
  )

  @spec create(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def create(conn, params) do
    with :ok <- Query.none(conn.query_params),
         {:ok, attributes} <- Document.attributes(params, "emails"),
         :ok <- Throttle.check(conn, attributes["email"]),
         :ok <- Identity.add_email(conn.assigns.current_user, attributes["email"]) do
      conn
      |> put_resp_header("cache-control", "no-store")
      |> Response.send_document(202, %{meta: %{message: @accepted}})
    else
      error -> send_error(conn, error)
    end
  end

  @spec verify(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def verify(conn, params) do
    with :ok <- Query.none(conn.query_params),
         {:ok, attributes} <- Document.attributes(params, "emailVerifications"),
         {:ok, _user} <- Identity.verify_email(attributes["token"]) do
      send_resp(conn, 204, "")
    else
      error -> send_error(conn, error)
    end
  end

  defp send_error(conn, {:error, {:too_many_requests, retry_after_s}}) do
    error = Error.new(429, detail: "too many links were requested; try again later")

    conn
    |> put_resp_header("retry-after", Integer.to_string(retry_after_s))
    |> Response.send_errors(429, [error])
  end

  defp send_error(conn, {:error, {:invalid, %{email: :required}}}),
    do:
      Response.send_errors(conn, 422, [
        Error.invalid_attribute("email", :required, "email is required")
      ])

  defp send_error(conn, {:error, {:invalid, %{email: :invalid_format}}}),
    do:
      Response.send_errors(conn, 422, [
        Error.invalid_attribute("email", :invalid_format, "email has an invalid format")
      ])

  defp send_error(conn, {:error, :invalid_link}) do
    error =
      Error.new(401,
        code: "invalid_verification_link",
        detail: "the link is invalid, expired, or already used; add the email again"
      )

    Response.send_errors(conn, 401, [error])
  end

  defp send_error(conn, {:error, reason}), do: Response.send_common_error(conn, reason)
end
