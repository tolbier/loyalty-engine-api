defmodule LoyaltyEngineApi.WebhookEndpoint.Controller do
  @moduledoc """
  The webhook endpoint of the current partner (D62): show, set, and rotate
  its secret. Only the partner's own users and operators acting for it reach
  it, after `LoyaltyEngineApi.Auth`, which admits no API key: a key that
  leaked could otherwise send the partner's events elsewhere.
  """

  use LoyaltyEngineApi, :controller
  use OpenApiSpex.ControllerSpecs

  alias LoyaltyEngine.Identity
  alias LoyaltyEngine.Webhooks
  alias LoyaltyEngineApi.AuditTrail
  alias LoyaltyEngineApi.JsonApi.Document
  alias LoyaltyEngineApi.JsonApi.Error
  alias LoyaltyEngineApi.JsonApi.OpenApiSchema
  alias LoyaltyEngineApi.JsonApi.Query
  alias LoyaltyEngineApi.JsonApi.Response
  alias LoyaltyEngineApi.WebhookEndpoint.JSON
  alias LoyaltyEngineApi.WebhookEndpoint.OpenApi

  tags(["Webhooks"])

  operation(:show,
    operation_id: "getWebhookEndpoint",
    summary: "Show the partner's webhook endpoint",
    description: """
    Its URL, whether it is enabled, and whether it is the demo receiver,
    without its secret. A partner without an endpoint gets one at the demo
    receiver the first time.
    """,
    parameters: [OpenApiSchema.partner_parameter()],
    security: OpenApiSchema.security(),
    responses:
      [{200, OpenApiSchema.response("The endpoint", OpenApi.EndpointDocument)}] ++
        OpenApiSchema.errors([400, 401, 403, 404, 406])
  )

  operation(:put,
    operation_id: "putWebhookEndpoint",
    summary: "Set the partner's webhook endpoint",
    description: """
    Creates the endpoint, an `https` URL that receives the partner's events
    signed with Standard Webhooks, with a new secret that is in this answer
    only; or updates its URL and whether it is enabled, keeping its secret.
    `demoReceiver: true` points it at the demo receiver instead of a `url`.
    """,
    parameters: [OpenApiSchema.partner_parameter(), OpenApiSchema.csrf_token_parameter()],
    security: OpenApiSchema.security(),
    request_body:
      {"A webhookEndpoints document", OpenApiSchema.media_type(), OpenApi.EndpointRequest,
       required: true},
    responses:
      [
        {201, OpenApiSchema.response("The new endpoint and its secret", OpenApi.SecretDocument)},
        {200, OpenApiSchema.response("The updated endpoint", OpenApi.EndpointDocument)}
      ] ++ OpenApiSchema.errors([400, 401, 403, 404, 406, 409, 415, 422])
  )

  operation(:rotate_secret,
    operation_id: "rotateWebhookSecret",
    summary: "Rotate the webhook endpoint's secret",
    description: "Replaces the secret; the new one is in this answer only.",
    parameters: [OpenApiSchema.partner_parameter(), OpenApiSchema.csrf_token_parameter()],
    security: OpenApiSchema.security(),
    responses:
      [{200, OpenApiSchema.response("The endpoint and its new secret", OpenApi.SecretDocument)}] ++
        OpenApiSchema.errors([400, 401, 403, 404, 406])
  )

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, _params) do
    with :ok <- Query.none(conn.query_params),
         :ok <- allowed(conn),
         {:ok, endpoint} <- Webhooks.fetch_endpoint(conn.assigns.partner_id) do
      Response.send_document(conn, 200, JSON.show(endpoint))
    else
      error -> send_error(conn, error)
    end
  end

  @spec put(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def put(conn, params) do
    with :ok <- Query.none(conn.query_params),
         :ok <- allowed(conn),
         {:ok, attributes} <- Document.attributes(params, "webhookEndpoints"),
         {:ok, {endpoint, outcome}} <-
           AuditTrail.record_with(
             conn,
             :webhook_endpoint_set,
             fn -> put_endpoint(conn.assigns.partner_id, attributes) end,
             fn {endpoint, _outcome} ->
               {change(:webhook_endpoint), %{url: endpoint.url, enabled: endpoint.enabled}}
             end
           ) do
      case outcome do
        :created -> Response.send_document(conn, 201, JSON.with_secret(endpoint))
        :updated -> Response.send_document(conn, 200, JSON.show(endpoint))
      end
    else
      error -> send_error(conn, error)
    end
  end

  @spec rotate_secret(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def rotate_secret(conn, _params) do
    with :ok <- Query.none(conn.query_params),
         :ok <- allowed(conn),
         {:ok, endpoint} <-
           AuditTrail.record_with(
             conn,
             :webhook_secret_rotated,
             fn -> Webhooks.rotate_secret(conn.assigns.partner_id) end,
             fn endpoint -> {change(:webhook_endpoint), %{url: endpoint.url}} end
           ) do
      Response.send_document(conn, 200, JSON.with_secret(endpoint))
    else
      error -> send_error(conn, error)
    end
  end

  defp allowed(conn) do
    if Identity.manages_partner?(conn.assigns.current_user, conn.assigns.partner_id),
      do: :ok,
      else: {:error, :not_allowed}
  end

  defp put_endpoint(partner_id, attributes) do
    attrs =
      for {key, value} <- attributes,
          key in ["url", "enabled", "demoReceiver"],
          into: %{},
          do: {attribute(key), value}

    case Webhooks.put_endpoint(partner_id, attrs) do
      {:ok, endpoint, outcome} -> {:ok, {endpoint, outcome}}
      {:error, %Ecto.Changeset{} = changeset} -> {:error, {:invalid, changeset}}
    end
  end

  defp attribute("url"), do: :url
  defp attribute("enabled"), do: :enabled
  defp attribute("demoReceiver"), do: :demo_receiver

  # A partner changes its one endpoint again and again, so each change is its
  # own subject in the audit log, which records an action once per subject.
  defp change(type), do: {type, Ecto.UUID.generate()}

  defp send_error(conn, {:error, {:invalid, changeset}}) do
    errors =
      for {field, {message, opts}} <- changeset.errors do
        Error.invalid_attribute(to_string(field), error_code(opts), "#{field} #{message}")
      end

    Response.send_errors(conn, 422, errors)
  end

  defp send_error(conn, {:error, :not_allowed}) do
    error =
      Error.new(403,
        code: "partner_user_required",
        detail: "only a user of the partner, or an operator, manages its webhook endpoint"
      )

    Response.send_errors(conn, 403, [error])
  end

  defp send_error(conn, {:error, :conflict}),
    do:
      Response.send_errors(conn, 409, [
        Error.new(409, detail: "the type must be webhookEndpoints")
      ])

  defp send_error(conn, {:error, :client_generated_id}),
    do: Response.send_errors(conn, 400, [Error.new(400)])

  defp send_error(conn, {:error, :partner_not_found}),
    do: Response.send_common_error(conn, :not_found)

  defp send_error(conn, {:error, :bad_request}),
    do: Response.send_common_error(conn, :bad_request)

  defp error_code(opts) do
    case opts[:validation] do
      :required -> "required"
      :length -> "too_long"
      _other -> "invalid_format"
    end
  end
end
