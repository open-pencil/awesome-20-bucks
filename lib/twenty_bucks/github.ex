defmodule TwentyBucks.GitHub do
  @moduledoc """
  OpenPencil's star and fork counts, read from the GitHub API at build time.

  The page renders without them when the API is unreachable or rate-limited, so a
  network hiccup never fails a build. Results are cached in the VM for ten minutes, so the
  dev server, which renders on every request, stays far inside the unauthenticated limit
  of 60 requests an hour. CI passes `GITHUB_TOKEN` for a higher limit.
  """

  @repo "open-pencil/open-pencil"
  @cache {__MODULE__, :stats}
  @ttl :timer.minutes(10)

  @type stats :: %{stars: String.t(), forks: String.t()}

  @doc ~s(Short star and fork counts such as `%{stars: "10.2k", forks: "1.1k"}`, or nil.)
  @spec stats() :: stats() | nil
  def stats do
    now = System.monotonic_time(:millisecond)

    case :persistent_term.get(@cache, nil) do
      {stats, fetched_at} when now - fetched_at < @ttl ->
        stats

      _ ->
        stats = fetch()
        :persistent_term.put(@cache, {stats, now})
        stats
    end
  end

  defp fetch do
    case Req.get("https://api.github.com/repos/#{@repo}", [retry: false] ++ auth()) do
      {:ok, %{status: 200, body: %{"stargazers_count" => stars, "forks_count" => forks}}} ->
        %{stars: short(stars), forks: short(forks)}

      _ ->
        nil
    end
  end

  @doc "The repository URL."
  @spec url() :: String.t()
  def url, do: "https://github.com/" <> @repo

  defp auth do
    case System.get_env("GITHUB_TOKEN") do
      token when token in [nil, ""] -> []
      token -> [auth: {:bearer, token}]
    end
  end

  defp short(n) when n >= 1000, do: "#{Float.round(n / 1000, 1)}k"
  defp short(n), do: Integer.to_string(n)
end
