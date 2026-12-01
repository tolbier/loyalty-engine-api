defmodule LoyaltyEngine.Umbrella.MixProject do
  use Mix.Project

  def project do
    [
      apps_path: "apps",
      version: "0.1.0",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      # Test support uses ExUnit, which comes with Elixir and is not a dependency.
      dialyzer: [
        plt_add_apps: [:ex_unit],
        plt_local_path: "priv/plts",
        plt_core_path: "priv/plts"
      ],
      aliases: aliases(),
      listeners: [Phoenix.CodeReloader],
      releases: releases()
    ]
  end

  # One release with both applications, deployed to Fly.io (docs/DEPLOYMENT.md).
  defp releases do
    [
      loyalty_engine_api: [
        applications: [loyalty_engine: :permanent, loyalty_engine_api: :permanent]
      ]
    ]
  end

  def cli do
    [
      preferred_envs: [quality: :test]
    ]
  end

  defp deps do
    [
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false}
    ]
  end

  defp aliases do
    [
      setup: ["cmd mix setup"],
      # The single quality command of D6, used locally and in CI. Forcing the
      # compilation shows every warning, including Boundary violations.
      quality: [
        "compile --force --warnings-as-errors",
        "format --check-formatted",
        "deps.unlock --check-unused",
        "credo --strict",
        "dialyzer",
        "test --cover"
      ]
    ]
  end
end
