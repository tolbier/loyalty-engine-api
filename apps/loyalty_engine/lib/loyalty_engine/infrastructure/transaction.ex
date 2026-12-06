defmodule LoyaltyEngine.Infrastructure.Transaction do
  @moduledoc """
  Database transactions that may nest, with jobs deferred until the outermost
  one commits (D57), such as an email that must not go out for a change that
  is rolled back. The deferred jobs live in the process that runs the
  transaction.
  """

  alias LoyaltyEngine.Infrastructure.Repo

  @jobs {__MODULE__, :after_commit}

  @typedoc "A job to run after the commit."
  @type job :: (-> term())

  @doc """
  Runs `fun` in a transaction, as `Repo.transact/1` does: `{:ok, value}`
  commits and `{:error, reason}` rolls back. Inside another transaction it
  joins it; the outermost one runs the deferred jobs, in order, after it
  commits, and discards them when it rolls back.
  """
  @spec run((-> {:ok, value} | {:error, reason})) :: {:ok, value} | {:error, reason}
        when value: term(), reason: term()
  def run(fun) do
    if Process.get(@jobs), do: Repo.transact(fun), else: run_outermost(fun)
  end

  @doc "Defers a job until the outermost transaction commits, or runs it now outside one."
  @spec after_commit(job()) :: :ok
  def after_commit(job) do
    case Process.get(@jobs) do
      nil -> job.()
      jobs -> Process.put(@jobs, [job | jobs])
    end

    :ok
  end

  defp run_outermost(fun) do
    Process.put(@jobs, [])

    {result, jobs} =
      try do
        result = Repo.transact(fun)
        {result, Process.get(@jobs)}
      after
        Process.delete(@jobs)
      end

    with {:ok, _value} <- result, do: jobs |> Enum.reverse() |> Enum.each(& &1.())
    result
  end
end
