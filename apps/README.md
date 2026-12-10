# Shiny apps

Each folder here is one Shiny app, published as an interactive demo at
`svanhedger.github.io/2830A/<folder>/`. That page is built in the site's style from
`src/_data/apps.yml` (title, intro text, "How this works", and an optional
"reveal" section with a picture, numbers and text), with the live app in the middle.
The app itself gets the site's fonts, colours and buttons automatically. The build turns it into a
[Shinylive](https://posit-dev.github.io/r-shinylive/) app, which runs R inside the
visitor's browser, so no Shiny server (or Posit account) is needed.

## Adding an app

1. Make a folder here, e.g. `apps/Power/`, with `app.R` (or `ui.R` and `server.R`)
   and any data files the app reads. Use paths relative to the app folder.
   Keep the R files to the interactive parts (inputs, buttons, outputs); put the
   explanatory text in `apps.yml` instead.
2. Add an entry for it to `src/_data/apps.yml` (copy the CLT one as a template).
3. Add an entry to `src/_data/tutorials.yml` with `url: /Power/` and `kind: demo`.
4. Push. The app appears at `svanhedger.github.io/2830A/Power/`.

The build stops with a message if a folder in `apps/` has no `apps.yml` entry, or the other way round.

## Things to know

- The folder name becomes part of the web address, so keep it short and without spaces.
- The app can only use packages that have WebAssembly builds. Base R and shiny work,
  as do most popular packages (ggplot2, dplyr, ...). The build fails with a message if
  a package isn't available.
- The first visit downloads R into the browser, which takes a few seconds. Later visits
  use the cached copy.
- To try an app locally, run it in RStudio as usual (without the page text), or
  `shinylive::export("apps/Power", "site")` then `httpuv::runStaticServer("site")`.
