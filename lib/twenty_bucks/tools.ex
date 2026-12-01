defmodule TwentyBucks.Tools do
  @moduledoc """
  The tools collection as the page, the social cards and the README see it.

  As an Astral plugin it fails the build on entries the schema cannot check: an active
  tool needs a motto, its source and a logo; an adjacent one a description; a dead one
  its fate and a source; and no price is negative.
  """

  @behaviour Astral.Plugin

  alias Astral.{Collection, Entry}

  @typedoc "A comparison column: its field, header, hint, source field, and whether a yes is bad news."
  @type feature :: %{
          key: atom(),
          label: String.t(),
          hint: String.t(),
          source: atom() | nil,
          bad: boolean()
        }

  @statuses ~w(active adjacent dead)
  @required %{
    "active" => [:motto, :motto_source, :logo],
    "adjacent" => [:description],
    "dead" => [:fate, :fate_source]
  }

  @features [
    %{
      key: :mcp,
      label: "MCP",
      hint: "Has an MCP server for agents",
      source: :mcp_source,
      bad: false
    },
    %{
      key: :meters_agent,
      label: "Meters your agent",
      hint: "Limits calls from an agent you already pay for",
      source: :meters_agent_source,
      bad: true
    },
    %{
      key: :figma_import,
      label: ".fig import",
      hint: "Imports Figma designs",
      source: :figma_import_source,
      bad: false
    },
    %{
      key: :open_format,
      label: "Open format",
      hint: "You can read your files without their app",
      source: nil,
      bad: false
    },
    %{
      key: :offline,
      label: "Offline",
      hint: "Works without a connection",
      source: nil,
      bad: false
    },
    %{key: :desktop, label: "Desktop", hint: "Has a desktop app", source: nil, bad: false},
    %{
      key: :open_source,
      label: "Open source",
      hint: "Source code is public",
      source: nil,
      bad: false
    }
  ]

  @categories [
    {:club, "The $20 Club", "About $20 per editor per month, give or take a lunch."},
    {:premium, "Premium Disruptors", "More than $25, because agents are expensive."},
    {:discount, "Discount Disruptors", "Under $15, for now."},
    {:unpriced, "Price Not Published", "Ask sales. We assume about $20."},
    {:free, "Free and Open Source", "Yours to keep, whatever happens to the company."}
  ]

  @doc "Identify this site-local plugin."
  @impl true
  @spec name() :: String.t()
  def name, do: "twenty-bucks:tools"

  @doc "Fail the build on entries the schema cannot check."
  @impl true
  @spec site_discovered(Astral.Site.t(), keyword()) :: Astral.Site.t()
  def site_discovered(site, _opts) do
    case for(
           entry <- Collection.entries(site, :tools),
           e <- errors(entry.data),
           do: "#{entry.slug}: #{e}"
         ) do
      [] -> site
      errors -> raise ArgumentError, "invalid tools:\n  " <> Enum.join(errors, "\n  ")
    end
  end

  defp errors(%{status: status} = data) when status in @statuses do
    missing =
      for field <- @required[status],
          is_nil(Map.get(data, field)),
          do: "#{status} tools need #{field}"

    negative =
      if is_integer(data.price) and data.price < 0, do: ["price cannot be negative"], else: []

    missing ++ negative
  end

  defp errors(_data), do: ["status must be one of #{Enum.join(@statuses, ", ")}"]

  @doc "The comparison columns, in table order."
  @spec features() :: [feature()]
  def features, do: @features

  @doc "Entries with the given status, sorted by name."
  @spec with_status(Astral.Site.t(), String.t()) :: [Entry.t()]
  def with_status(site, status) do
    site
    |> Collection.entries(:tools)
    |> Enum.filter(&(&1.data.status == status))
    |> Enum.sort_by(&String.downcase(&1.data.name))
  end

  @doc "Active competitors, most popular first by Tranco rank, unranked last; ours is excluded."
  @spec competitors(Astral.Site.t()) :: [Entry.t()]
  def competitors(site) do
    site
    |> with_status("active")
    |> Enum.reject(& &1.data.ours)
    |> Enum.sort_by(&{is_nil(&1.data.tranco), &1.data.tranco, String.downcase(&1.data.name)})
  end

  @doc "Our own tool, if the collection has one."
  @spec ours(Astral.Site.t()) :: Entry.t() | nil
  def ours(site), do: site |> with_status("active") |> Enum.find(& &1.data.ours)

  @doc "The market map rows: ours first, then competitors."
  @spec market(Astral.Site.t()) :: [Entry.t()]
  def market(site), do: List.wrap(ours(site)) ++ competitors(site)

  @doc "Headline figures for the first screen and the social card."
  @spec stats(Astral.Site.t()) :: %{
          competitors: non_neg_integer(),
          about_twenty: non_neg_integer(),
          metering: non_neg_integer()
        }
  def stats(site) do
    tools = competitors(site)

    %{
      competitors: length(tools),
      about_twenty: Enum.count(tools, &about_twenty?(&1.data.price)),
      metering: Enum.count(tools, & &1.data.meters_agent)
    }
  end

  @doc "Whether a price counts as “about $20”."
  @spec about_twenty?(integer() | nil) :: boolean()
  def about_twenty?(price), do: price in 15..25

  @doc """
  Priced tools grouped into $5 columns for the price strip, from $0 to the highest price.

  Each column is `{price, tools}`; tools stack with ours at the bottom.
  """
  @spec price_strip(Astral.Site.t()) :: [{non_neg_integer(), [Entry.t()]}]
  def price_strip(site) do
    priced = site |> market() |> Enum.filter(&is_integer(&1.data.price))
    columns = Enum.group_by(priced, &(round(&1.data.price / 5) * 5))
    top = columns |> Map.keys() |> Enum.max(fn -> 0 end)

    for price <- 0..top//5, do: {price, Map.get(columns, price, [])}
  end

  @doc "One line for a tool's page description and social card."
  @spec summary(map()) :: String.t()
  def summary(%{fate: fate}) when is_binary(fate), do: fate
  def summary(%{motto: motto}) when is_binary(motto), do: "“#{motto}”"
  def summary(%{description: description}) when is_binary(description), do: description
  def summary(_data), do: ""

  @doc "The price as people say it: “$20 a month”, “Free”, or nothing when unknown."
  @spec price_label(integer() | nil) :: String.t() | nil
  def price_label(nil), do: nil
  def price_label(0), do: "Free"
  def price_label(price), do: "$#{price} a month"

  @doc "The `data-*` attributes the market map sorts by: name, price and each feature."
  @spec sort_keys(Entry.t()) :: [{String.t(), String.t()}]
  def sort_keys(%Entry{data: data}) do
    features = for %{key: key} <- @features, do: {"data-#{key}", flag(Map.get(data, key))}

    [
      {"data-name", String.downcase(data.name)},
      {"data-rank", to_string(data.tranco)},
      {"data-price", to_string(data.price)}
      | features
    ]
  end

  defp flag(true), do: "1"
  defp flag(false), do: "0"
  defp flag(nil), do: ""

  @doc "A Tranco rank as people read it: `#4,979`, or nil when unranked."
  @spec rank_label(pos_integer() | nil) :: String.t() | nil
  def rank_label(nil), do: nil

  def rank_label(rank) do
    digits = rank |> Integer.to_string() |> String.reverse()

    "#" <>
      (digits |> String.graphemes() |> Enum.chunk_every(3) |> Enum.join(",") |> String.reverse())
  end

  @doc "Tranco's list, for linking the popularity column to its source."
  @spec tranco_url() :: String.t()
  def tranco_url, do: "https://tranco-list.eu"

  @doc "How a tool sells AI, in words."
  @spec ai_label(String.t() | nil) :: String.t() | nil
  def ai_label("credits"), do: "Sells AI credits"
  def ai_label("byo-agent"), do: "Bring your own agent"
  def ai_label("both"), do: "AI credits or your own agent"
  def ai_label("none"), do: "No AI"
  def ai_label(nil), do: nil

  @doc "The README categories in order, each with its active tools; ours comes first."
  @spec categories(Astral.Site.t()) :: [{String.t(), String.t(), [Entry.t()]}]
  def categories(site) do
    grouped = site |> market() |> Enum.group_by(&category(&1.data))

    for {key, title, blurb} <- @categories,
        tools = Map.get(grouped, key, []),
        tools != [],
        do: {title, blurb, tools}
  end

  defp category(%{open_source: true}), do: :free
  defp category(%{price: nil}), do: :unpriced
  defp category(%{price: 0}), do: :free
  defp category(%{price: price}) when price > 25, do: :premium
  defp category(%{price: price}) when price < 15, do: :discount
  defp category(_data), do: :club

  @doc "Every tool as plain data for `/tools.json`, sorted by slug."
  @spec to_json(Astral.Site.t()) :: String.t()
  def to_json(site) do
    site
    |> Collection.entries(:tools)
    |> Enum.sort_by(& &1.slug)
    |> Enum.map(&(&1.data |> Map.drop([:logo, :ours, :donate]) |> Map.put(:slug, &1.slug)))
    |> JSON.encode!()
  end
end
