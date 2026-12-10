defmodule LoyaltyEngine.Infrastructure.Outage do
  @moduledoc """
  Waits out the moments when the database is unavailable, for work in the
  background that nobody waits for, such as the imports (D68): it has no
  connection to give, or it ends those it had.
  """

  require Logger

  @first_pause_ms 50
  @longest_pause_ms 5_000

  # How PostgreSQL ends the connections when it stops.
  @shutdown_codes [:admin_shutdown, :crash_shutdown]

  @doc """
  Calls the function, again and again while the database is unavailable, with
  growing pauses, and returns its result. Any other error is raised. The
  function may have changed the database before it fails, so it must be one
  that can be repeated.
  """
  @spec wait_out((-> result)) :: result when result: term()
  def wait_out(fun), do: attempt(fun, @first_pause_ms)

  defp attempt(fun, pause) do
    fun.()
  rescue
    error in [DBConnection.ConnectionError, Postgrex.Error] ->
      if not outage?(error), do: reraise(error, __STACKTRACE__)

      Logger.error("the database is unavailable: " <> Exception.message(error))
      Process.sleep(pause)
      attempt(fun, min(pause * 2, @longest_pause_ms))
  end

  defp outage?(%DBConnection.ConnectionError{}), do: true
  defp outage?(%Postgrex.Error{postgres: %{code: code}}), do: code in @shutdown_codes
  defp outage?(%Postgrex.Error{}), do: false
end
