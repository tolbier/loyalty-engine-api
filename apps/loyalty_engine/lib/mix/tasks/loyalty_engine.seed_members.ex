defmodule Mix.Tasks.LoyaltyEngine.SeedMembers do
  @shortdoc "Enrols fake customers of the demo partner, 100 by default"

  @moduledoc """
  Enrols fake customers of the demo partner, with their wallets and without
  notices, for trying the API and the web client with a full members list.
  Customers already enrolled are kept, so running it again creates only the
  missing ones.

      mix loyalty_engine.seed_members
      mix loyalty_engine.seed_members --count 20

  A release has no Mix; it runs `LoyaltyEngine.Release.seed_members/1`.
  """

  use Mix.Task
  use Boundary, classify_to: LoyaltyEngine

  alias LoyaltyEngine.Release

  @default_count 100

  @requirements ["app.start"]

  @impl true
  @spec run([String.t()]) :: :ok
  def run(args) do
    case OptionParser.parse(args, strict: [count: :integer]) do
      {opts, [], []} -> opts |> Keyword.get(:count, @default_count) |> seed()
      _usage -> usage()
    end
  end

  defp seed(count) when count > 0,
    do: count |> Release.register_fake_members() |> Release.describe_seed() |> Mix.shell().info()

  defp seed(_count), do: usage()

  @spec usage() :: no_return()
  defp usage, do: Mix.raise("Usage: mix loyalty_engine.seed_members [--count N], with N above 0")
end
