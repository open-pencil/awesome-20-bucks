import Astral.Config

root "."
outdir "dist"

site do
  markdown extension: [table: true, strikethrough: true]
end

layouts do
  default "base"
end

assets do
  entry "app.ts"
  url_prefix "/assets"
end

collection :tools, "content/tools" do
  permalink "/tools/:slug/"
  layout "tool"

  schema do
    field :name, :string, required: true
    field :url, :string, required: true
    # active: in the market map. adjacent: prompt-to-app builders. dead: the Graveyard.
    field :status, :string, default: "active"
    # When someone last checked the facts below.
    field :checked, :date, required: true
    # Active tools need all three; TwentyBucks.Tools checks this at build time.
    # Their own headline, word for word.
    field :motto, :string
    field :motto_source, :string
    field :logo, :image
    # Adjacent tools: one objective sentence. Dead tools: what happened, and where it shows.
    field :description, :string
    field :fate, :string
    field :fate_source, :string

    # Cheapest paid plan, USD per editor per month, billed monthly. 0 = free.
    field :price, :integer
    # Anything unusual: annual-only, per workspace, promo.
    field :price_note, :string
    field :price_source, :string
    field :free_tier, :string
    # credits | byo-agent | both | none
    field :ai, :string
    field :mcp, :boolean
    field :mcp_source, :string
    # Limits calls from an agent you already pay for (Claude Code, Codex, Cursor).
    field :meters_agent, :boolean
    field :meters_agent_note, :string
    field :meters_agent_source, :string
    field :figma_import, :boolean
    field :figma_import_source, :string
    # You can read your files without their app.
    field :open_format, :boolean
    field :offline, :boolean
    field :desktop, :boolean
    field :open_source, :boolean, default: false
    field :raised, :string
    field :raised_source, :string
    field :launched, :integer
    # Tranco traffic rank of the tool's domain, refreshed by `mix tranco`. Lower is busier.
    field :tranco, :integer

    # Set only by maintainers.
    field :ours, :boolean, default: false
    field :donate, :string
  end
end

plugin Astral.Plugin.Sitemap, site_url: "https://twentybucks.ventures"
plugin TwentyBucks.Tools
plugin TwentyBucks.LLMs
plugin TwentyBucks.SocialImages
plugin TwentyBucks.Readme

get "/tools.json", content_type: "application/json" do
  TwentyBucks.Tools.to_json(site)
end
