defmodule LoyaltyEngine.QueryLog do
  @moduledoc "Tells which queries a test makes."

  @query [:loyalty_engine, :infrastructure, :repo, :query]

  @doc """
  The table of each query that the function makes in this process, in order;
  `nil` for those without one, such as the start of a transaction.
  """
  def sources(fun) do
    test = self()
    handler = make_ref()

    :telemetry.attach(
      handler,
      @query,
      fn _event, _measurements, %{source: source}, _config ->
        if self() == test, do: send(test, {handler, source})
      end,
      nil
    )

    fun.()
    :telemetry.detach(handler)
    received(handler)
  end

  defp received(handler) do
    receive do
      {^handler, source} -> [source | received(handler)]
    after
      0 -> []
    end
  end
end
