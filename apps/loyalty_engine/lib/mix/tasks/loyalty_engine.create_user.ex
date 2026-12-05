defmodule Mix.Tasks.LoyaltyEngine.CreateUser do
  @shortdoc "Creates a user who can sign in, optionally an operator"

  @moduledoc """
  Creates a user who can sign in with a magic link (D42). Users are not
  created by signing up: the first operator comes from this task, and
  operators create the rest from step 7.6.

      mix loyalty_engine.create_user ada@example.com --operator
      mix loyalty_engine.create_user grace@acme.com --partner PARTNER_ID

  A release has no Mix; it runs `LoyaltyEngine.Release.create_user/2`.
  """

  use Mix.Task
  use Boundary, classify_to: LoyaltyEngine

  @requirements ["app.start"]

  @impl true
  @spec run([String.t()]) :: :ok
  def run(args) do
    case OptionParser.parse(args, strict: [operator: :boolean, partner: :string]) do
      {opts, [email], []} ->
        email |> LoyaltyEngine.Release.register_user(opts) |> report()

      _usage ->
        Mix.raise(
          "Usage: mix loyalty_engine.create_user EMAIL [--operator] [--partner PARTNER_ID]"
        )
    end
  end

  defp report({:ok, message}), do: Mix.shell().info(message)
  defp report({:error, message}), do: Mix.raise(message)
end
