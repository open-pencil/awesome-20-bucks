defmodule TwentyBucks.LLMs do
  @moduledoc """
  `/llms.txt` through `Astral.Plugin.LLMs`, with sections built from the tools collection.

  Astral's plugin reads its sections from config, before entries are discovered, and
  titles entry pages from frontmatter `title`. Tools are named by `name`, so this plugin
  builds the sections at render time: one per market category, each link titled with the
  tool's name and described by its price and motto, then the adjacent tools, the
  Graveyard, and the machine-readable data.
  """

  @behaviour Astral.Plugin

  alias Astral.Plugin.LLMs
  alias TwentyBucks.{GitHub, Site, Tools}

  @doc "Identify this site-local plugin."
  @impl true
  @spec name() :: String.t()
  def name, do: "twenty-bucks:llms"

  @doc "Register `/llms.txt` the way Astral's plugin does."
  @impl true
  @spec routes(Astral.Site.t(), keyword()) :: [Astral.Route.t()]
  def routes(site, _opts), do: LLMs.routes(site, options(site))

  @doc "Render `/llms.txt` with sections from the current tools."
  @impl true
  @spec render_route(Astral.Route.t(), Astral.Site.t(), keyword()) ::
          {:ok, iodata(), String.t()} | {:error, term()} | nil
  def render_route(route, site, _opts), do: LLMs.render_route(route, site, options(site))

  defp options(site) do
    [
      title: Site.name(),
      description:
        "A sourced, dated comparison of the design tools that want the $20 a month you pay " <>
          "for Figma, and the case for free, open-source design harnesses.",
      site_url: Site.url(),
      sections: sections(site)
    ]
  end

  defp sections(site) do
    categories =
      for {title, _blurb, tools} <- Tools.categories(site) do
        {title, Enum.map(tools, &link/1)}
      end

    categories ++
      [
        {"Adjacent: Prompt to App", site |> Tools.with_status("adjacent") |> Enum.map(&link/1)},
        {"Graveyard", site |> Tools.with_status("dead") |> Enum.map(&link/1)},
        {"Optional",
         [
           %{
             url: Site.url() <> "/tools.json",
             title: "tools.json",
             description: "Every tool and fact as JSON"
           },
           %{
             url: "https://github.com/open-pencil/awesome-20-bucks",
             title: "Source",
             description: "Add a tool or correct one with a pull request"
           },
           %{url: GitHub.url(), title: "OpenPencil", description: "The free, open-source one"}
         ]}
      ]
  end

  defp link(entry) do
    details = [Tools.price_label(entry.data.price), Tools.summary(entry.data)]
    description = details |> Enum.reject(&(&1 in [nil, ""])) |> Enum.join(". ")
    %{url: entry.route_path, title: entry.data.name, description: description}
  end
end
