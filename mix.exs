defmodule Eink.MixProject do
  use Mix.Project

  @version "0.1.0"

  def project do
    [
      app: :eink,
      version: @version,
      elixir: "~> 1.15",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      name: "Eink",
      description: "A modern TUI framework for Elixir — port of Ink (React for CLIs)",
      package: package(),
      docs: docs(),
      dialyzer: [plt_add_apps: [:ex_unit]]
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp deps do
    [
      # Development & Testing
      {:ex_doc, "~> 0.31", only: :dev, runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false}
    ]
  end

  defp package do
    [
      licenses: ["MIT"],
      links: %{"GitHub" => "https://github.com/mpurdon/eink"}
    ]
  end

  defp docs do
    [
      main: "Eink",
      extras: ["README.md", "AGENTS.md"]
    ]
  end
end
