defmodule TwentyBucks.Site do
  @moduledoc "Shared identity for page metadata and social cards."

  @doc "The site's display name."
  @spec name() :: String.t()
  def name, do: "Awesome $20 Bucks"

  @doc "The public domain, used as a short display label."
  @spec domain() :: String.t()
  def domain, do: "twentybucks.ventures"

  @doc "The canonical site origin."
  @spec url() :: String.t()
  def url, do: "https://" <> domain()

  @doc "Resolve a site path against the canonical origin."
  @spec absolute_url(String.t()) :: String.t()
  def absolute_url(path), do: url() |> URI.merge(path) |> URI.to_string()

  @doc "The home page title, also drawn on the default social card."
  @spec title() :: String.t()
  def title, do: "Where should you invest your $20?"

  @doc "The default description for the site and its social card."
  @spec description(non_neg_integer()) :: String.t()
  def description(count) do
    "Prices, mottos and traffic ranks of #{count} design tools after Figma's $20/mo seat, " <>
      "and who meters your agent."
  end

  @doc "Our own asterisk: the editor is free, and the hosted Cloud we sell is optional."
  @spec cloud_note() :: String.t()
  def cloud_note do
    "The editor is free. We also sell optional hosted Cloud, and its server is open source, " <>
      "so you can run your own. Yes, we see it."
  end

  @doc "Where the $20 comes from: Figma's Professional Full seat, billed monthly."
  @spec figma_pricing() :: String.t()
  def figma_pricing, do: "https://www.figma.com/pricing/"
end
