# Add a tool

Building a design tool that wants your $20? Welcome to the market. Add yourself in one pull request:

1. Create `content/tools/<slug>.md`. Copy an existing entry.
2. Put a square SVG or PNG logo at `content/tools/logos/<slug>.svg`.
3. Fill in the frontmatter. The build checks it against the schema in `astral.config.exs`.

```yaml
---
name: Kite
url: https://kite.new
motto: Kite is a design tool.        # their headline, word for word
motto_source: https://kite.new       # where the motto appears
checked: 2026-12-01                  # when you checked these facts
logo: ./logos/kite.svg
price: 20                            # cheapest paid plan, USD per editor per month, monthly billing
price_note: $16 billed yearly        # optional: annual-only, per workspace, promo
free_tier: 3 files, 100 agent actions a week
ai: byo-agent                        # credits | byo-agent | both | none
mcp: true
meters_agent: true                   # limits calls from an agent you already pay for
meters_agent_note: 100 agent actions a week on Free
meters_agent_source: https://kite.new/pricing
figma_import: true
open_format: false                   # you can read your files without their app
offline: false
desktop: true
open_source: false
raised: $12M                         # optional
raised_source: https://…             # required with raised
launched: 2026
---

Optional notes, shown on the tool's own page.
```

Two lighter kinds of entry need no logo or motto:

```yaml
# A prompt-to-app builder that also wants the $20
status: adjacent
description: Generates React apps from prompts.   # one objective sentence

# A tool that did not make it
status: dead
fate: Discontinued.
fate_source: https://…                             # the page that shows it
```

Leave `tranco` out: `mix tranco` fills in the traffic rank, and a weekly workflow keeps it current. Run `mix astral.build` before committing: it regenerates the list in `README.md`, and CI fails if the committed README is out of date. Never edit the list in the README by hand.

## Rules

- Only facts you can link to. Leave a field out if you are not sure; the table shows `?`.
- Mottos are quoted exactly. No paraphrasing, no editorialising.
- Visual design or canvas tools only. Prompt-to-app builders are a different market.
- Corrections from vendors are welcome. Include a link to the page that shows the change.

## License

By contributing, you agree that tool entries and README changes are released under [CC0 1.0](LICENSES/CC0-1.0.txt) and code changes under the [MIT License](LICENSE). Add a logo only if it is the company's own, taken from its site; logos stay their owners' property.
