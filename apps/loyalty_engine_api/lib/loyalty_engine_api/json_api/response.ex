defmodule LoyaltyEngineApi.JsonApi.Response do
  @moduledoc """
  Sends JSON:API documents with the JSON:API media type, without parameters,
  as the specification requires.
  """

  import Plug.Conn

  alias LoyaltyEngineApi.JsonApi.Error

  @media_type "application/vnd.api+json"

  @doc "The JSON:API media type."
  @spec media_type() :: String.t()
  def media_type, do: @media_type

  @doc "Sets the JSON:API media type as the response content type."
  @spec put_media_type(Plug.Conn.t()) :: Plug.Conn.t()
  def put_media_type(conn), do: put_resp_content_type(conn, @media_type, nil)

  @doc "Sends a document with a status."
  @spec send_document(Plug.Conn.t(), Plug.Conn.status(), map()) :: Plug.Conn.t()
  def send_document(conn, status, document) do
    conn
    |> put_media_type()
    |> put_status(status)
    |> Phoenix.Controller.json(document)
  end

  @doc "Sends an error document with the status of its errors."
  @spec send_errors(Plug.Conn.t(), Plug.Conn.status(), [Error.t()]) ::
          Plug.Conn.t()
  def send_errors(conn, status, errors), do: send_document(conn, status, %{errors: errors})

  @typedoc "A reason every capability answers the same way."
  @type common_error ::
          :bad_request
          | :invalid_page
          | :not_found
          | :client_generated_id
          | {:conflict, String.t()}

  @doc """
  Sends the error of a reason that every capability shares: `400` for a bad
  request, an invalid page, or a request document with a client-generated
  id, `404` for a resource that is not found, and `409` for a request
  document of another type than the endpoint's (step 8.11).
  """
  @spec send_common_error(Plug.Conn.t(), common_error()) :: Plug.Conn.t()
  def send_common_error(conn, :not_found), do: send_errors(conn, 404, [Error.new(404)])

  def send_common_error(conn, {:conflict, type}),
    do: send_errors(conn, 409, [Error.new(409, detail: "the type must be #{type}")])

  def send_common_error(conn, reason)
      when reason in [:bad_request, :invalid_page, :client_generated_id],
      do: send_errors(conn, 400, [Error.new(400)])
end
