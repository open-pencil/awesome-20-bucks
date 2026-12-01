defmodule Awesome20Bucks.MixProject do
  use Mix.Project

  def project do
    [
      app: :awesome_20_bucks,
      version: "0.1.0",
      elixir: "~> 1.18",
      deps: deps(),
      aliases: aliases()
    ]
  end

  def application, do: [extra_applications: [:logger]]

  defp deps do
    [
      {:astral, "~> 0.8.0"},
      {:skia, "~> 0.3.8"},
      {:req, "~> 0.6"},
      {:lumis, "~> 0.10"},
      {:lumis_wasm_markdown, "~> 0.26"},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false}
    ]
  end

  defp aliases do
    [
      check: [
        "format --check-formatted",
        "compile --warnings-as-errors --force",
        "credo --strict"
      ]
    ]
  end
end
