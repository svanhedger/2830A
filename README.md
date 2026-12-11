# 2830A

Course page for Psychology 2830A: Research in Psychology (Huron University College), at <https://svanhedger.github.io/2830A/>.

Built with [Eleventy](https://www.11ty.dev/). Every push to `main` rebuilds the site and publishes it through GitHub Actions.

## Adding a tutorial (R Markdown)

1. Knit the `.Rmd` to HTML in RStudio. No need to add a menu: the course bar is added to the top automatically.
2. Save the HTML as `content/tutorials/<folder>/index.html`. It appears at `svanhedger.github.io/2830A/tutorials/<folder>/`.
3. Optional: put the `.Rmd` (and any data or images) in `content/tutorials/resources/<Folder>/`.
4. Add an entry to `src/_data/tutorials.yml` (title, unit, folder, and optionally topic and code). The comments at the top of that file explain each field.

## Adding practice problems (PDF or DOCX)

1. Put the file, and its answer key if there is one, in `content/practice/`.
2. Add an entry to `src/_data/practice.yml` (title, unit, file, and optionally answers).

## Adding a Shiny app (interactive demo)

Put the app in its own folder in `apps/` (see `apps/README.md`) and list it in `tutorials.yml` with `kind: demo`. The build exports it with Shinylive, so it runs in the browser with no Shiny server.

## Units

The sections on both pages come from `src/_data/units.yml`, which follows the unit headings of the textbook, *Introduction to Statistics in the Psychological Sciences* (<https://umsystem.pressbooks.pub/isps/>).

## Other files

- `src/` holds the page templates (`index.njk`, `tutorials/`, `practice/`) and the stylesheet.
- `content/` is copied to the site as-is: the knitted tutorials, practice files and images.
- `apps/` holds the Shiny apps; `scripts/export-apps.R` turns them into Shinylive pages during the build.
- `make_preview.py` builds `preview/`, a copy you can open straight from disk (without the Shiny apps).
- `scripts/preview.R` builds the whole site, Shiny apps included, and serves it at `http://127.0.0.1:8000/` (run it from RStudio with `source("scripts/preview.R")`; see `apps/README.md`).

The build stops with a clear message if a data file points to a tutorial folder, code file or practice file that doesn't exist.
