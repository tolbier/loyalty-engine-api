defmodule LoyaltyEngine.MixProject do
  use Mix.Project

  def project do
    [
      app: :loyalty_engine,
      version: "0.1.0",
      build_path: "../../_build",
      config_path: "../../config/config.exs",
      deps_path: "../../deps",
      lockfile: "../../mix.lock",
      elixir: "~> 1.20",
      compilers: [:boundary] ++ Mix.compilers(),
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps(),
      # The quality command requires 90% line coverage of the domain (D6). Test
      # support is not domain code.
      test_coverage: [
        summary: [threshold: 90],
        ignore_modules: [
          LoyaltyEngine.DataCase,
          LoyaltyEngine.SqlConstraints,
          LoyaltyEngine.TestTypes,
          LoyaltyEngine.Health.DatabaseCheckerMock,
          LoyaltyEngine.Accounts.MemberRegistrarMock,
          LoyaltyEngine.Accounts.MemberListerMock,
          LoyaltyEngine.Accounts.MemberFetcherMock,
          LoyaltyEngine.Loyalty.WalletOpenerMock,
          LoyaltyEngine.Loyalty.WalletFetcherMock,
          LoyaltyEngine.Loyalty.WalletListerMock
        ]
      ]
    ]
  end

  def application do
    [
      mod: {LoyaltyEngine.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp deps do
    [
      {:boundary, "~> 0.12.0", runtime: false},
      {:mox, "~> 1.3", only: :test},
      {:phoenix_pubsub, "~> 2.4"},
      {:ecto_sql, "~> 3.13"},
      {:postgrex, ">= 0.0.0"},
      {:jason, "~> 1.2"}
    ]
  end

  defp aliases do
    [
      setup: ["deps.get", "ecto.setup"],
      "ecto.setup": ["ecto.create", "ecto.migrate", "run #{__DIR__}/priv/repo/seeds.exs"],
      "ecto.reset": ["ecto.drop", "ecto.setup"],
      test: ["ecto.create --quiet", "ecto.migrate --quiet", "test"]
    ]
  end
end
