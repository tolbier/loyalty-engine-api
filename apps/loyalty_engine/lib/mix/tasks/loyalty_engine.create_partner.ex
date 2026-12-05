defmodule Mix.Tasks.LoyaltyEngine.CreatePartner do
  @shortdoc "Creates a partner with its first program"

  @moduledoc """
  Creates a partner and its first program, whose currency code is unique on
  the platform (D45). The program takes the partner's name unless `--program`
  names it. `--user` creates its first partner user in the same transaction,
  without emailing them (D51); more users are created with
  `loyalty_engine.create_user --partner`.

      mix loyalty_engine.create_partner Acme --currency ACME
      mix loyalty_engine.create_partner Acme --currency ACME --program "Acme Points" --user ada@acme.com

  A release has no Mix; it runs `LoyaltyEngine.Release.create_partner/2`.
  """

  use Mix.Task
  use Boundary, classify_to: LoyaltyEngine

  @requirements ["app.start"]

  @impl true
  @spec run([String.t()]) :: :ok
  def run(args) do
    case OptionParser.parse(args, strict: [currency: :string, program: :string, user: :string]) do
      {opts, [name], []} -> if opts[:currency], do: report(name, opts), else: usage()
      _usage -> usage()
    end
  end

  defp report(name, opts) do
    case LoyaltyEngine.Release.register_partner(name, opts) do
      {:ok, message} -> Mix.shell().info(message)
      {:error, message} -> Mix.raise(message)
    end
  end

  @spec usage() :: no_return()
  defp usage,
    do:
      Mix.raise(
        "Usage: mix loyalty_engine.create_partner NAME --currency CODE [--program NAME] [--user EMAIL]"
      )
end
