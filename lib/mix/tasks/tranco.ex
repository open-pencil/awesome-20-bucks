defmodule Mix.Tasks.Tranco do
  @shortdoc "Refresh each active tool's Tranco popularity rank"

  @moduledoc """
  Writes each active tool's [Tranco](https://tranco-list.eu) rank into its entry as `tranco`.

      mix tranco

  Tranco ranks websites by traffic and publishes the ranking daily. The rank is read for
  the registrable domain of the tool's `url`; a tool on a domain shared with a bigger
  product, such as Google Stitch on `withgoogle.com` or Claude Design on `claude.com`, is
  skipped, and a domain outside the ranking loses its rank. The API allows one query a second, so the task waits between requests.
  """

  use Mix.Task

  @api "https://tranco-list.eu/api/ranks/domain/"
  @pause :timer.seconds(1) + 100
  # Domains that rank a whole company rather than the tool: Google Stitch lives on
  # withgoogle.com, claude.com is all of Claude, and getartcraft.com hosts every ArtCraft app.
  @shared ~w(withgoogle.com claude.com getartcraft.com)

  @impl Mix.Task
  def run(_args) do
    Application.ensure_all_started(:req)

    for path <- Path.wildcard("content/tools/*.md"),
        text = File.read!(path),
        active?(text),
        domain = domain(text),
        domain not in @shared do
      rank = rank(domain)
      File.write!(path, put_rank(text, rank))
      Mix.shell().info("#{Path.basename(path, ".md")}: #{domain} #{rank || "not ranked"}")
      Process.sleep(@pause)
    end
  end

  defp active?(text), do: not String.contains?(text, ["\nstatus: adjacent", "\nstatus: dead"])

  defp domain(text) do
    [_, url] = Regex.run(~r/^url: "?([^"\n]+)"?$/m, text)
    host = URI.parse(url).host |> String.replace_prefix("www.", "")
    host |> String.split(".") |> Enum.take(-2) |> Enum.join(".")
  end

  defp rank(domain) do
    case Req.get(@api <> domain, retry: :transient) do
      {:ok, %{status: 200, body: %{"ranks" => [%{"rank" => rank} | _]}}} -> rank
      _ -> nil
    end
  end

  # Replace the tranco line, or add it at the end of the frontmatter; drop it when unranked.
  defp put_rank(text, rank) do
    "---\n" <> rest = text
    [frontmatter, body] = String.split(rest, "\n---\n", parts: 2)
    lines = frontmatter |> String.split("\n") |> Enum.reject(&String.starts_with?(&1, "tranco:"))
    lines = if rank, do: lines ++ ["tranco: #{rank}"], else: lines
    "---\n" <> Enum.join(lines, "\n") <> "\n---\n" <> body
  end
end
