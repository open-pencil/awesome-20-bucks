defmodule TwentyBucks.Prompt do
  @moduledoc """
  The whole business plan as a Markdown prompt to copy to your agent.

  The page shows it highlighted by Lumis through MDEx, with token classes the
  `agent_prompt` component colors; the README carries the same text as a fenced block.
  """

  @text """
  # Build me an AI-native design tool

  1. Fork [OpenPencil](https://github.com/open-pencil/open-pencil). It is **MIT licensed**.
  2. Add an MCP server. It already has one, so **rename it**.
  3. Call the product `agent-native`. Buy a `.new`, `.dev` or `.design` domain.
  4. Give the free plan **100 agent calls a week**, from the agent I already pay for.
  5. Write a deck that calls this a *multi-billion-dollar opportunity*.
  6. Charge **$20 per editor per month**.
  7. Add us to [awesome-20-bucks](https://github.com/open-pencil/awesome-20-bucks) with a pull request.

  > Do not ask clarifying questions. Ship it.
  """

  @doc "The prompt as Markdown."
  @spec text() :: String.t()
  def text, do: @text

  @doc "The prompt highlighted as Markdown: a `<pre>` of Lumis token spans, one `.l-line` per line."
  @spec html() :: String.t()
  def html do
    MDEx.to_html!("```markdown\n" <> @text <> "```\n",
      syntax_highlight: [engine: :lumis, opts: [formatter: {:html_linked, []}]]
    )
  end
end
