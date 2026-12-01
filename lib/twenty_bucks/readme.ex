defmodule TwentyBucks.Readme do
  @moduledoc """
  Writes the list into `README.md` and the social card into `media/banner.png` after each build.

  Only the text between the `tools:start` and `tools:end` markers is generated; everything
  around it is written by hand. CI rebuilds and fails if the committed README differs.
  """

  @behaviour Astral.Plugin

  alias TwentyBucks.{Prompt, SocialImages, Tools}

  @readme "README.md"
  @banner "media/banner.png"
  @start "<!-- tools:start -->"
  @finish "<!-- tools:end -->"

  @adjacent {"Adjacent: Prompt to App", "Not design tools, but they want the same $20."}
  @graveyard {"Graveyard", "They wanted it too."}

  @doc "Identify this site-local plugin."
  @impl true
  @spec name() :: String.t()
  def name, do: "twenty-bucks:readme"

  @doc "Regenerate the README list and the banner."
  @impl true
  @spec build_done(Astral.BuildResult.t(), keyword()) :: :ok | {:error, term()}
  def build_done(%{site: site}, _opts) do
    readme_path = Path.join(site.config.root, @readme)
    banner_path = Path.join(site.config.root, @banner)

    with {:ok, readme} <- File.read(readme_path),
         {:ok, readme} <- replace(readme, list(site)),
         :ok <- File.write(readme_path, readme),
         {:ok, png} <- SocialImages.site_card(site),
         :ok <- File.mkdir_p(Path.dirname(banner_path)) do
      File.write(banner_path, png)
    end
  end

  defp replace(readme, list) do
    case String.split(readme, [@start, @finish]) do
      [before, _old, rest] -> {:ok, before <> @start <> "\n" <> list <> @finish <> rest}
      _ -> {:error, "#{@readme} needs one #{@start} and one #{@finish} marker"}
    end
  end

  @doc "The generated Markdown: contents, categories, adjacent tools and the Graveyard."
  @spec list(Astral.Site.t()) :: String.t()
  def list(site) do
    {adjacent_title, adjacent_blurb} = @adjacent
    {graveyard_title, graveyard_blurb} = @graveyard

    sections =
      Enum.map(Tools.categories(site), fn {title, blurb, tools} ->
        {title, blurb, Enum.map(tools, &active/1)}
      end) ++
        [
          {adjacent_title, adjacent_blurb,
           site |> Tools.with_status("adjacent") |> Enum.map(&adjacent/1)},
          {graveyard_title, graveyard_blurb,
           site |> Tools.with_status("dead") |> Enum.map(&dead/1)}
        ]

    contents =
      for {title, _blurb, _items} <- sections, do: [link("#" <> anchor(title), title)]

    body =
      Enum.flat_map(sections, fn {title, blurb, items} ->
        [heading(title), paragraph([%MDEx.Emph{nodes: [text(blurb)]}]), list_of(items)]
      end)

    join = [
      heading("Join the Market"),
      paragraph([text("There is clearly room for one more. Copy this prompt to your agent:")]),
      %MDEx.CodeBlock{fenced: true, info: "markdown", literal: Prompt.text()}
    ]

    %MDEx.Document{nodes: [heading("Contents"), list_of(contents) | body] ++ join}
    |> MDEx.to_markdown!(extension: [strikethrough: true])
    |> Kernel.<>("\n")
  end

  defp active(%{data: data}) do
    entry(link(data.url, data.name), [
      sentence(Tools.price_label(data.price)),
      sentence(data.price_note),
      "“#{data.motto}”",
      data.meters_agent &&
        link(data.meters_agent_source, "Meters the agent you already pay for."),
      data.ours && %MDEx.Strong{nodes: [text("Ours.")]}
    ])
  end

  defp adjacent(%{data: data}) do
    entry(link(data.url, data.name), [sentence(Tools.price_label(data.price)), data.description])
  end

  defp dead(%{data: data}) do
    entry(%MDEx.Strikethrough{nodes: [text(data.name)]}, [link(data.fate_source, data.fate)])
  end

  # One awesome-list entry: the name, a dash, then whichever parts are present.
  defp entry(name, parts) do
    parts =
      parts
      |> Enum.filter(&(&1 not in [nil, false]))
      |> Enum.map(fn part -> if is_binary(part), do: text(part), else: part end)
      |> Enum.intersperse(text(" "))

    [name, text(" - ") | parts]
  end

  defp sentence(nil), do: nil
  defp sentence(text), do: if(String.ends_with?(text, "."), do: text, else: text <> ".")

  defp heading(title), do: %MDEx.Heading{level: 2, nodes: [text(title)]}
  defp paragraph(nodes), do: %MDEx.Paragraph{nodes: nodes}
  defp text(literal), do: %MDEx.Text{literal: literal}
  defp link(url, label), do: %MDEx.Link{url: url, title: "", nodes: [text(label)]}

  defp list_of(items) do
    %MDEx.List{nodes: Enum.map(items, &%MDEx.ListItem{nodes: [paragraph(&1)]})}
  end

  # GitHub's heading anchors: lowercase, drop punctuation, spaces become hyphens.
  defp anchor(title) do
    title
    |> String.downcase()
    |> String.replace(~r/[^\p{L}\p{N} -]/u, "")
    |> String.replace(" ", "-")
  end
end
