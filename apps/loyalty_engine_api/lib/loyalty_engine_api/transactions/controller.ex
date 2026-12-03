defmodule LoyaltyEngineApi.Transactions.Controller do
  @moduledoc """
  Ledger endpoints: the actions earn, redeem, and reversal, the transaction
  they create, and the paginated transaction history of a wallet (D18). Each action requires the `Idempotency-Key` header
  and answers `201` with the transaction and its `Location`, also for a retry
  with the same key and request (D28).
  """

  use LoyaltyEngineApi, :controller

  alias LoyaltyEngine.Ledger
  alias LoyaltyEngineApi.JsonApi.Error
  alias LoyaltyEngineApi.JsonApi.Query
  alias LoyaltyEngineApi.JsonApi.Response
  alias LoyaltyEngineApi.Transactions.JSON
  alias LoyaltyEngineApi.Transactions.Params

  @spec earn(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def earn(conn, params), do: move(conn, params, &Ledger.earn_points/1)

  @spec redeem(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def redeem(conn, params), do: move(conn, params, &Ledger.redeem_points/1)

  @spec reverse(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def reverse(conn, params) do
    with :ok <- Query.none(conn.query_params),
         {:ok, attrs} <- Params.reversal(params, idempotency_keys(conn)),
         {:ok, transaction} <- Ledger.reverse_transaction(attrs) do
      send_created(conn, transaction)
    else
      error -> send_error(conn, error)
    end
  end

  @spec index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def index(conn, %{"wallet_id" => wallet_id}) do
    with {:ok, page} <- Query.page(conn.query_params),
         {:ok, listing} <- Ledger.list_transactions(wallet_id, page) do
      Response.send_document(conn, 200, JSON.index(listing))
    else
      error -> send_error(conn, error)
    end
  end

  @spec show(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def show(conn, %{"id" => id}) do
    with :ok <- Query.none(conn.query_params),
         {:ok, transaction} <- Ledger.fetch_transaction(id) do
      Response.send_document(conn, 200, JSON.show(transaction))
    else
      error -> send_error(conn, error)
    end
  end

  defp move(conn, params, action) do
    with :ok <- Query.none(conn.query_params),
         {:ok, attrs} <- Params.movement(params, idempotency_keys(conn)),
         {:ok, transaction} <- action.(attrs) do
      send_created(conn, transaction)
    else
      error -> send_error(conn, error)
    end
  end

  defp idempotency_keys(conn), do: get_req_header(conn, "idempotency-key")

  defp send_created(conn, transaction) do
    conn
    |> put_resp_header("location", JSON.path(transaction.public_id))
    |> Response.send_document(201, JSON.show(transaction))
  end

  defp send_error(conn, {:error, {:invalid, %{idempotency_key: _code}}}) do
    error =
      Error.new(400,
        code: "invalid_idempotency_key",
        detail: "Idempotency-Key must have 1 to 255 printable ASCII characters",
        header: "Idempotency-Key"
      )

    Response.send_errors(conn, 400, [error])
  end

  defp send_error(conn, {:error, {:invalid, errors}}) do
    errors =
      for {field, code} <- errors do
        Error.new(422,
          code: Atom.to_string(code),
          title: "Invalid attribute",
          detail: invalid_detail(Params.attribute_name(field), code),
          pointer: "/data/attributes/#{Params.attribute_name(field)}"
        )
      end

    Response.send_errors(conn, 422, errors)
  end

  defp send_error(conn, {:error, :idempotency_key_missing}) do
    error =
      Error.new(400,
        code: "idempotency_key_missing",
        detail: "actions that move points require an Idempotency-Key header",
        header: "Idempotency-Key"
      )

    Response.send_errors(conn, 400, [error])
  end

  defp send_error(conn, {:error, :program_not_found}),
    do: send_attribute_error(conn, "unknown_currency", "currency", "no program has this currency")

  defp send_error(conn, {:error, :unknown_reason}),
    do: send_attribute_error(conn, "unknown_reason", "reason", "no reversal reason has this code")

  defp send_error(conn, {:error, reason})
       when reason in [
              :idempotency_key_reused,
              :insufficient_balance,
              :already_reversed,
              :not_reversible
            ] do
    error = Error.new(422, code: Atom.to_string(reason), detail: rule_detail(reason))
    Response.send_errors(conn, 422, [error])
  end

  defp send_error(conn, {:error, reason})
       when reason in [:wallet_not_found, :transaction_not_found],
       do: Response.send_common_error(conn, :not_found)

  defp send_error(conn, {:error, :client_generated_id}) do
    error =
      Error.new(403, code: "client_generated_id", detail: "the server generates transaction ids")

    Response.send_errors(conn, 403, [error])
  end

  defp send_error(conn, {:error, :conflict}),
    do: Response.send_errors(conn, 409, [Error.new(409, detail: "the type must be transactions")])

  defp send_error(conn, {:error, reason})
       when reason in [:bad_request, :invalid_page, :not_found],
       do: Response.send_common_error(conn, reason)

  defp send_attribute_error(conn, code, attribute, detail) do
    error =
      Error.new(422,
        code: code,
        title: "Invalid attribute",
        detail: detail,
        pointer: "/data/attributes/#{attribute}"
      )

    Response.send_errors(conn, 422, [error])
  end

  defp invalid_detail(attribute, :required), do: "#{attribute} is required"
  defp invalid_detail(attribute, :not_positive), do: "#{attribute} must be greater than zero"

  defp invalid_detail(attribute, :too_large),
    do: "#{attribute} is larger than #{LoyaltyEngine.Ledger.max_amount()}"

  defp invalid_detail(attribute, :too_long), do: "#{attribute} is longer than 255 characters"
  defp invalid_detail(attribute, :invalid_format), do: "#{attribute} has an invalid format"

  defp rule_detail(:idempotency_key_reused),
    do: "the Idempotency-Key was already used for another request"

  defp rule_detail(:insufficient_balance), do: "the balance does not cover the amount"
  defp rule_detail(:already_reversed), do: "the transaction was already reversed"
  defp rule_detail(:not_reversible), do: "a reversal cannot be reversed"
end
