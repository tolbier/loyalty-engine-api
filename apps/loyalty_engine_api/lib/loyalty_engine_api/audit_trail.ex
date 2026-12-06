defmodule LoyaltyEngineApi.AuditTrail do
  @moduledoc """
  Makes a controller's change and records it in the audit log (D57), in one
  transaction: who did it, the API key or the user of the request, with
  their name or email, for which partner, and on which subject.
  """

  alias LoyaltyEngine.Audit

  @typedoc "What was done, as `Audit` names it."
  @type action :: atom()

  @typedoc "What it was done on: a type and a public id."
  @type subject :: {atom(), Ecto.UUID.t()}

  @doc """
  Runs `change` and, when it returns `{:ok, result}`, records the action on
  the subject that `subject_of` takes from the result. The partner is the
  one `partner_of` takes from the result, when given, or else the request's:
  the one `PartnerScope` chose, or the user's own.
  """
  @spec record_with(
          Plug.Conn.t(),
          action(),
          (-> {:ok, result} | {:error, reason}),
          (result -> subject()),
          (result -> Ecto.UUID.t()) | nil
        ) :: {:ok, result} | {:error, reason}
        when result: term(), reason: term()
  def record_with(conn, action, change, subject_of, partner_of \\ nil) do
    Audit.record_with(action, actor(conn.assigns), change, fn result ->
      {partner(conn.assigns, partner_of, result), subject_of.(result)}
    end)
  end

  defp actor(%{current_api_key: %{public_id: id, name: name}}), do: {:api_key, id, name}
  defp actor(%{current_user: %{public_id: id, email: email}}), do: {:user, id, email}

  defp partner(assigns, nil, _result),
    do: Map.get_lazy(assigns, :partner_id, fn -> assigns.current_user.partner_id end)

  defp partner(_assigns, partner_of, result), do: partner_of.(result)
end
