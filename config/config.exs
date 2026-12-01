import Config

config :mdex_native, syntax_highlighter: :lumis

config :volt, :tailwind,
  css: Path.expand("../assets/app.css", __DIR__),
  name: "site",
  dev_url: "/assets/site.css"
