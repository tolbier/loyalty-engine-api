defmodule LoyaltyEngineApi.ApiKeys.Controller do
  @moduledoc """
  The API keys of the current partner user's partner (D42, D47): list,
  create, revoke, and archive, the deletion for good of a revoked key. Every action runs after `LoyaltyEngineApi.Auth`, which
  admits a user's session or personal token and not an API key. A user of no
  partner answers `403`.
  """

  use LoyaltyEngineApi, :controller
  use OpenApiSpex.ControllerSpecs

  alias LoyaltyEngine.Identity
  alias LoyaltyEngineApi.ApiKeys.JSON
  alias LoyaltyEngineApi.ApiKeys.OpenApi
  alias LoyaltyEngineApi.AuditTrail
  alias LoyaltyEngineApi.JsonApi.Document
  alias LoyaltyEngineApi.JsonApi.Error
  alias LoyaltyEngineApi.JsonApi.OpenApiSchema
  alias LoyaltyEngineApi.JsonApi.Query
  alias LoyaltyEngineApi.JsonApi.Response

  tags(["API keys"])

  operation(:index,
    operation_id: "listApiKeys",
    summary: "List the partner's API keys",
    description:
      "Every key of the partner, revoked ones included, oldest first, without secrets.",
    parameters: [OpenApiSchema.partner_parameter()],
    security: OpenApiSchema.security(),
    responses:
      [{200, OpenApiSchema.response("The partner's API keys", OpenApi.ApiKeyCollection)}] ++
        OpenApiSchema.errors([400, 401, 403, 404, 406])
  )

  operation(:create,
    operation_id: "createApiKey",
    summary: "Create an API key",
    description: """
    Creates a key for the partner's systems, sent as `Authorization: Bearer
    <key>`, which acts as the partner. The secret is in the answer only; store
    it then.
    """,
    parameters: [OpenApiSchema.partner_parameter(), OpenApiSchema.csrf_token_parameter()],
    security: OpenApiSchema.security(),
    request_body:
      {"An apiKeys document", OpenApiSchema.media_type(), OpenApi.ApiKeyCreation, required: true},
    responses:
      [{201, OpenApiSchema.response("The key and its secret", OpenApi.CreatedApiKeyDocument)}] ++
        OpenApiSchema.errors([400, 401, 403, 404, 406, 409, 415, 422])
  )

  operation(:revoke,
    operation_id: "revokeApiKey",
    summary: "Revoke an API key",
    description:
      "A revoked key never authenticates again; it stays in the list with its last use.",
    parameters: [
      OpenApiSchema.partner_parameter(),
      OpenApiSchema.id_parameter(:id, "Public id of the key"),
      OpenApiSchema.csrf_token_parameter()
    ],
    security: OpenApiSchema.security(),
    responses:
      [{200, OpenApiSchema.response("The revoked key", OpenApi.ApiKeyDocument)}] ++
        OpenApiSchema.errors([400, 401, 403, 404, 406])
  )

  operation(:archive,
    operation_id: "archiveApiKey",
    summary: "Delete a revoked API key for good",
    description: """
    Archives a revoked key: it leaves the list for good, while the transactions
    it moved still name it. A key not yet revoked answers `409`
    `api_key_active`; revoke it first.
    """,
    parameters: [
      OpenApiSchema.partner_parameter(),
      OpenApiSchema.id_parameter(:id, "Public id of the key"),
      OpenApiSchema.csrf_token_parameter()
    ],
    security: OpenApiSchema.security(),
    responses: [{204, "Archived"}] ++ OpenApiSchema.errors([400, 401, 403, 404, 406, 409])
  )

  @spec index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def index(conn, _params) do
    with :ok <- Query.none(conn.query_params),
         {:ok, api_keys} <-
           Identity.list_api_keys(conn.assigns.current_user, conn.assigns.partner_id) do
      Response.send_document(conn, 200, JSON.index(api_keys))
    else
      error -> send_error(conn, error)
    end
  end

  @spec create(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def create(conn, params) do
    with :ok <- Query.none(conn.query_params),
         {:ok, attributes} <- Document.attributes(params, "apiKeys"),
         {:ok, %{api_key: api_key, secret: secret}} <-
           AuditTrail.record_with(
             conn,
             :api_key_created,
             fn ->
               Identity.create_api_key(conn.assigns.current_user, conn.assigns.partner_id, %{
                 name: attributes["name"]
               })
             end,
             &{{:api_key, &1.api_key.public_id}, %{name: &1.api_key.name}}
           ) do
      conn
      |> put_resp_header("location", JSON.path(api_key))
      |> Response.send_document(201, JSON.created(api_key, secret))
    else
      error -> send_error(conn, error)
    end
  end

  @spec revoke(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def revoke(conn, %{"id" => id}) do
    with :ok <- Query.none(conn.query_params),
         {:ok, api_key} <-
           AuditTrail.record_with(
             conn,
             :api_key_revoked,
             fn ->
               Identity.revoke_api_key(conn.assigns.current_user, conn.assigns.partner_id, id)
             end,
             &{{:api_key, &1.public_id}, %{name: &1.name}}
           ) do
      Response.send_document(conn, 200, JSON.show(api_key))
    else
      error -> send_error(conn, error)
    end
  end

  @spec archive(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def archive(conn, %{"id" => id}) do
    with :ok <- Query.none(conn.query_params),
         {:ok, _api_key} <-
           AuditTrail.record_with(
             conn,
             :api_key_archived,
             fn ->
               Identity.archive_api_key(conn.assigns.current_user, conn.assigns.partner_id, id)
             end,
             &{{:api_key, &1.public_id}, %{name: &1.name}}
           ) do
      send_resp(conn, 204, "")
    else
      error -> send_error(conn, error)
    end
  end

  defp send_error(conn, {:error, :active}) do
    error = Error.new(409, code: "api_key_active", detail: "revoke the key before deleting it")
    Response.send_errors(conn, 409, [error])
  end

  defp send_error(conn, {:error, {:invalid, errors}}) do
    errors =
      for {field, code} <- errors,
          do: Error.invalid_attribute(to_string(field), code, detail(field, code))

    Response.send_errors(conn, 422, errors)
  end

  defp send_error(conn, {:error, :not_allowed}) do
    error =
      Error.new(403,
        code: "partner_user_required",
        detail: "only a user of the partner, or an operator, manages its API keys"
      )

    Response.send_errors(conn, 403, [error])
  end

  defp send_error(conn, {:error, reason}), do: Response.send_common_error(conn, reason)

  defp detail(field, :required), do: "#{field} is required"
  defp detail(field, :too_long), do: "#{field} is longer than 100 characters"
  defp detail(field, :invalid_format), do: "#{field} has an invalid format"
end
