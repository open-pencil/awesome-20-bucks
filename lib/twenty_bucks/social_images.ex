defmodule TwentyBucks.SocialImages do
  @moduledoc """
  Social cards and icons drawn with Skia through Astral's generated routes.

  The site card carries the headline figures and the price strip with every tool's logo;
  each tool's card carries its logo, price, motto and the features we know. Cards share
  the site's banknote green, lime and coral. Inter and Inter Tight are bundled in
  `priv/fonts/` with their license, so builds never depend on installed fonts.
  """

  @behaviour Astral.Plugin

  import Skia, only: [canvas: 2, clear: 2, image: 3, line: 2, rect: 2, text: 3, to_png: 1]

  alias Astral.{Collection, Entry, Route}
  alias Skia.{Font, Typeface}
  alias TwentyBucks.{Site, Tools}

  @colors %{
    ground: "#00463c",
    tile: "#ffffff",
    ink: "#ffffff",
    muted: "#a9c4bd",
    lime: "#e6f5c8",
    coral: "#ff6f59",
    rule: "#2b6a5f"
  }

  @width 1200
  @height 630
  @inset 64
  @content @width - 2 * @inset
  @top 64

  @fonts %{
    display: "InterTight-Bold.ttf",
    regular: "Inter-Regular.ttf",
    bold: "Inter-Bold.ttf"
  }

  # Tab icons are a lone "$" on a rounded tile, legible at 16px; the Apple touch icon has
  # room for "$20" and stays square, because iOS masks it to its own shape.
  @icons [
    {"/favicon-16.png", %{size: 16, label: "$", rounded: true}},
    {"/favicon-32.png", %{size: 32, label: "$", rounded: true}},
    {"/favicon.png", %{size: 64, label: "$", rounded: true}},
    {"/apple-touch-icon.png", %{size: 180, label: "$20", rounded: false}}
  ]

  # A column taller than `rows` tiles wraps into side-by-side stacks, as on the page.
  @strip %{bottom: 562, tile: 26, gap: 5, label: 18, rows: 6}
  @marks %{top: 438, row: 50, size: 24, mark: 20, gap: 34}
  @footer %{rule: 524, baseline: 572, size: 24}

  @doc "Identify this site-local plugin."
  @impl true
  @spec name() :: String.t()
  def name, do: "twenty-bucks:social-images"

  @doc "The card path for a tool page, or the site card."
  @spec path(String.t() | nil) :: String.t()
  def path(route \\ nil)
  def path(nil), do: "/social/site.png"
  def path(route), do: "/social" <> String.trim_trailing(route, "/") <> ".png"

  @doc "Register the site card, a card per tool, and the icons."
  @impl true
  @spec routes(Astral.Site.t(), keyword()) :: [Route.t()]
  def routes(site, _opts) do
    cards =
      for entry <- Collection.entries(site, :tools) do
        png_route(site, path(entry.route_path), :tool_card, %{slug: entry.slug})
      end

    icons = for {icon_path, icon} <- @icons, do: png_route(site, icon_path, :icon, icon)

    [png_route(site, path(), :site_card, %{}) | cards] ++ icons
  end

  @doc "Render generated PNG routes identically in development and static builds."
  @impl true
  @spec render_route(Route.t(), Astral.Site.t(), keyword()) ::
          {:ok, binary(), String.t()} | {:error, term()} | nil
  def render_route(%Route{kind: :site_card}, site, _opts), do: as_png(site_card(site))

  def render_route(%Route{kind: :icon, assigns: icon}, _site, _opts), do: as_png(icon(icon))

  def render_route(%Route{kind: :tool_card, assigns: %{slug: slug}}, site, _opts) do
    entry = site |> Collection.entries(:tools) |> Enum.find(&(&1.slug == slug))
    as_png(tool_card(entry, site))
  end

  def render_route(_route, _site, _opts), do: nil

  defp as_png({:ok, png}), do: {:ok, png, "image/png"}
  defp as_png(error), do: error

  @doc "The site card: headline, four figures, and the price strip of the whole market."
  @spec site_card(Astral.Site.t()) :: {:ok, binary()} | {:error, term()}
  def site_card(site) do
    stats = Tools.stats(site)

    figures = [
      {"#{stats.competitors}", "want Figma's $20", @colors.ink},
      {"#{stats.about_twenty}", "charge about $20/mo", @colors.ink},
      {"#{stats.metering}", "meter your agent", @colors.coral},
      {"$0", "for OpenPencil", @colors.lime}
    ]

    with {:ok, faces} <- typefaces(),
         {:ok, logos} <- logos(Tools.market(site), 52) do
      canvas(@width, @height)
      |> clear(@colors.ground)
      |> masthead(faces)
      |> block(Site.title(), faces.display,
        x: @inset,
        y: 118,
        width: 620,
        size: 68,
        line_height: 74,
        max_lines: 2
      )
      |> figures(figures, faces)
      |> strip(Tools.price_strip(site), logos, faces)
      |> to_png()
    end
  end

  @doc "A tool's card: logo, name, price, motto, the features we know, and its place in the market."
  @spec tool_card(Entry.t() | nil, Astral.Site.t()) :: {:ok, binary()} | {:error, term()}
  def tool_card(nil, _site), do: {:error, :unknown_tool}

  def tool_card(%Entry{data: data} = entry, site) do
    with {:ok, faces} <- typefaces(),
         {:ok, logos} <- logos(if(data.logo, do: [entry], else: []), 192) do
      name_x = if data.logo, do: @inset + 124, else: @inset

      canvas(@width, @height)
      |> clear(@colors.ground)
      |> masthead(faces)
      |> then(&if(data.logo, do: tile(&1, logos[entry.slug], @inset, 130, 96), else: &1))
      |> block(data.name, faces.display, x: name_x, y: 138, width: 620, size: 76, max_lines: 1)
      |> strike(data, name_x, faces)
      |> price(data.price, faces)
      |> block(Tools.summary(data), faces.regular,
        x: @inset,
        y: 268,
        width: if(data.price, do: 760, else: @content),
        size: 34,
        line_height: 44,
        max_lines: 3,
        fill: @colors.lime
      )
      |> marks(features(data), faces)
      |> footer(standing(entry, site), faces)
      |> to_png()
    end
  end

  @doc "An icon: the label in lime on banknote green, on a rounded tile or a full square."
  @spec icon(%{size: pos_integer(), label: String.t(), rounded: boolean()}) ::
          {:ok, binary()} | {:error, term()}
  def icon(%{size: size, label: label, rounded: rounded}) do
    with {:ok, faces} <- typefaces() do
      # A lone glyph fills most of the tile; "$20" needs room for three.
      font_size = if String.length(label) == 1, do: size * 0.78, else: size * 0.44
      tile = if rounded, do: [radius: size * 0.22], else: []

      canvas(size, size)
      |> clear("#00000000")
      |> rect([x: 0, y: 0, width: size, height: size, fill: @colors.ground] ++ tile)
      |> text(label,
        x: (size - width(label, faces.display, font_size)) / 2,
        y: size * 0.5 + font_size * 0.36,
        font: Font.new(faces.display),
        size: font_size,
        fill: @colors.lime
      )
      |> to_png()
    end
  end

  # The brand at the top left, the domain at the top right.
  defp masthead(document, faces) do
    document
    |> text(Site.name(),
      x: @inset,
      y: @top + 22,
      font: Font.new(faces.bold),
      size: 24,
      fill: @colors.ink
    )
    |> text(Site.domain(),
      x: @inset + @content - width(Site.domain(), faces.regular, 24),
      y: @top + 22,
      font: Font.new(faces.regular),
      size: 24,
      fill: @colors.lime
    )
  end

  # Two columns of big numbers with their labels, to the right of the headline.
  defp figures(document, figures, faces) do
    figures
    |> Enum.with_index()
    |> Enum.reduce(document, fn {{value, label, color}, index}, document ->
      x = 720 + rem(index, 2) * 200
      y = 150 + div(index, 2) * 104

      document
      |> text(value, x: x, y: y + 44, font: Font.new(faces.display), size: 56, fill: color)
      |> text(label,
        x: x,
        y: y + 74,
        font: Font.new(faces.regular),
        size: 20,
        fill: @colors.muted
      )
    end)
  end

  # Logo tiles stacked in $5 columns over an axis, like the strip on the home page.
  defp strip(document, columns, logos, faces) do
    column_width = @content / length(columns)

    document =
      line(document,
        from: {@inset, @strip.bottom},
        to: {@inset + @content, @strip.bottom},
        stroke: @colors.rule,
        stroke_width: 2
      )

    columns
    |> Enum.with_index()
    |> Enum.reduce(document, fn {{price, tools}, index}, document ->
      center = @inset + column_width * (index + 0.5)

      document
      |> stack(tools, logos, center)
      |> club(price, rows_used(tools), center, faces)
      |> centered(
        "$#{price}",
        center,
        @strip.bottom + 30,
        faces.regular,
        @strip.label,
        @colors.muted
      )
    end)
  end

  # Tiles fill each row left to right from the bottom up; a short top row sits on the right,
  # as on the page.
  defp stack(document, tools, logos, center) do
    stacks = stacks(tools)
    right = center + (stacks * (@strip.tile + @strip.gap) - @strip.gap) / 2

    tools
    |> Enum.chunk_every(stacks)
    |> Enum.with_index(1)
    |> Enum.reduce(document, fn {row_tools, row}, document ->
      stack_row(document, row_tools, logos, right, stack_top(row))
    end)
  end

  defp stack_row(document, tools, logos, right, y) do
    pitch = @strip.tile + @strip.gap
    left = right - (length(tools) * pitch - @strip.gap)

    tools
    |> Enum.with_index()
    |> Enum.reduce(document, fn {tool, column}, document ->
      x = left + column * pitch
      document = tile(document, logos[tool.slug], x, y, @strip.tile)
      if tool.data.ours, do: ring(document, x, y, @strip.tile), else: document
    end)
  end

  defp stacks(tools), do: max(1, div(length(tools) + @strip.rows - 1, @strip.rows))
  defp rows_used(tools), do: div(length(tools) + stacks(tools) - 1, stacks(tools))

  defp club(document, 20, count, center, faces) do
    top = stack_top(count)

    centered(document, "Figma's $20/mo", center, top - 12, faces.bold, 16, @colors.lime)
  end

  defp club(document, _price, _count, _center, _faces), do: document

  defp stack_top(rows), do: @strip.bottom - 10 - rows * (@strip.tile + @strip.gap) + @strip.gap

  defp centered(document, label, center, baseline, face, size, color) do
    text(document, label,
      x: center - width(label, face, size) / 2,
      y: baseline,
      font: Font.new(face),
      size: size,
      fill: color
    )
  end

  # The price, right-aligned beside the name; nothing when unknown.
  defp price(document, nil, _faces), do: document

  defp price(document, price, faces) do
    value = "$#{price}"
    caption = if price == 0, do: "free and open source", else: "per editor per month"

    document
    |> text(value,
      x: @inset + @content - width(value, faces.display, 120),
      y: 232,
      font: Font.new(faces.display),
      size: 120,
      fill: @colors.ink
    )
    |> text(caption,
      x: @inset + @content - width(caption, faces.regular, 22),
      y: 268,
      font: Font.new(faces.regular),
      size: 22,
      fill: @colors.muted
    )
  end

  # Where the tool stands: a ruled line at the foot of its card.
  defp footer(document, label, faces) do
    document
    |> line(
      from: {@inset, @footer.rule},
      to: {@inset + @content, @footer.rule},
      stroke: @colors.rule,
      stroke_width: 2
    )
    |> text(label,
      x: @inset,
      y: @footer.baseline,
      font: Font.new(faces.regular),
      size: @footer.size,
      fill: @colors.muted
    )
  end

  defp standing(%Entry{data: %{ours: true}}, _site), do: "The free one. Invest $20 instead."

  defp standing(%Entry{data: %{open_source: true, price: 0}}, _site),
    do: "Free and open source. Doesn't want your $20."

  defp standing(%Entry{data: %{status: "dead"}}, site),
    do: "One of #{length(Tools.with_status(site, "dead"))} in the Graveyard of the $20 market."

  defp standing(%Entry{data: %{status: "adjacent"}}, _site),
    do: "Not a design tool, but it wants the same $20."

  defp standing(_entry, site),
    do: "One of #{Tools.stats(site).competitors} tools that want your $20."

  # A dead tool's name gets a coral line through it.
  defp strike(document, %{status: "dead", name: name}, x, faces) do
    y = 138 + 46

    line(document,
      from: {x, y},
      to: {x + width(name, faces.display, 76), y},
      stroke: @colors.coral,
      stroke_width: 6
    )
  end

  defp strike(document, _data, _x, _faces), do: document

  # Known features as ✓ or ✗ marks with labels, wrapping onto a second row.
  defp marks(document, items, faces) do
    {document, _x, _y} =
      Enum.reduce(items, {document, @inset, @marks.top}, fn {label, value, good},
                                                            {document, x, y} ->
        item_width = @marks.mark + 10 + width(label, faces.regular, @marks.size)
        {x, y} = if x + item_width > @inset + @content, do: {@inset, y + @marks.row}, else: {x, y}
        color = if good, do: @colors.lime, else: @colors.coral

        document =
          document
          |> mark(value, x, y - @marks.mark + 2, color)
          |> text(label,
            x: x + @marks.mark + 10,
            y: y,
            font: Font.new(faces.regular),
            size: @marks.size,
            fill: @colors.ink
          )

        {document, x + item_width + @marks.gap, y}
      end)

    document
  end

  defp features(%{status: status}) when status != "active", do: []

  defp features(data) do
    for %{key: key, label: label, bad: bad} <- Tools.features(),
        is_boolean(Map.get(data, key)),
        do: {label, Map.get(data, key), Map.get(data, key) != bad}
  end

  # A check or a cross drawn as strokes, so it never depends on font coverage.
  defp mark(document, value, x, y, color) do
    s = @marks.mark
    style = [stroke: color, stroke_width: 3, stroke_cap: :round]

    strokes =
      if value,
        do: [{{0.12, 0.55}, {0.4, 0.82}}, {{0.4, 0.82}, {0.9, 0.2}}],
        else: [{{0.2, 0.2}, {0.8, 0.8}}, {{0.8, 0.2}, {0.2, 0.8}}]

    Enum.reduce(strokes, document, fn {{x1, y1}, {x2, y2}}, document ->
      line(document, [from: {x + s * x1, y + s * y1}, to: {x + s * x2, y + s * y2}] ++ style)
    end)
  end

  # A logo on a white rounded tile, so dark marks read on green.
  defp tile(document, logo, x, y, size) do
    inset = size * 0.15

    document
    |> rect(x: x, y: y, width: size, height: size, radius: size * 0.25, fill: @colors.tile)
    |> image(logo, x: x + inset, y: y + inset, width: size - 2 * inset, height: size - 2 * inset)
  end

  defp ring(document, x, y, size) do
    rect(document,
      x: x - 4,
      y: y - 4,
      width: size + 8,
      height: size + 8,
      radius: size * 0.35,
      stroke: @colors.lime,
      stroke_width: 2.5
    )
  end

  # Paragraph text in a box, bounded by max_lines with an ellipsis.
  defp block(document, content, face, opts) do
    size = Keyword.fetch!(opts, :size)
    line_height = Keyword.get(opts, :line_height, size * 1.1)
    max_lines = Keyword.fetch!(opts, :max_lines)

    text(document, content,
      x: Keyword.fetch!(opts, :x),
      y: Keyword.fetch!(opts, :y),
      width: Keyword.fetch!(opts, :width),
      height: line_height * max_lines,
      font: Font.new(face),
      size: size,
      fill: Keyword.get(opts, :fill, @colors.ink),
      max_lines: max_lines,
      ellipsis: "…",
      line_height: line_height
    )
  end

  # Logos rasterized at the given pixel size, keyed by slug.
  defp logos(entries, size) do
    Enum.reduce_while(entries, {:ok, %{}}, fn entry, {:ok, acc} ->
      with {:ok, thumbnail} <- Image.thumbnail(entry.data.logo.path, size, height: size),
           {:ok, png} <- Image.write(thumbnail, :memory, suffix: ".png"),
           {:ok, logo} <- Skia.Image.decode(png) do
        {:cont, {:ok, Map.put(acc, entry.slug, logo)}}
      else
        error -> {:halt, error}
      end
    end)
  end

  defp typefaces do
    Enum.reduce_while(@fonts, {:ok, %{}}, fn {key, file}, {:ok, faces} ->
      case :awesome_20_bucks
           |> Application.app_dir("priv/fonts/#{file}")
           |> Typeface.load_path() do
        {:ok, face} -> {:cont, {:ok, Map.put(faces, key, face)}}
        error -> {:halt, error}
      end
    end)
  end

  defp width(text, face, size) do
    {:ok, %{width: width}} = Skia.measure_text(text, font: Font.new(face), size: size)
    width
  end

  defp png_route(site, path, kind, assigns) do
    Route.new(path, site.config, kind: kind, content_type: "image/png", assigns: assigns)
  end
end
