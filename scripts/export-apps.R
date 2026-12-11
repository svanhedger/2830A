# Export every Shiny app in apps/ to a static Shinylive version in _site/.
# apps/<Name>/ (with app.R, or ui.R + server.R) is published at
# svanhedger.github.io/2830A/apps/<Name>/ and shown inside the site-styled page at
# /2830A/<Name>/ (built by Eleventy from src/_data/apps.yml). The apps run R in the visitor's browser
# (webR), so no Shiny server is needed.
# Run after Eleventy has built _site/:  Rscript scripts/export-apps.R
# (scripts/preview.R calls it with another folder: Rscript scripts/export-apps.R _preview)

out <- commandArgs(trailingOnly = TRUE)[1]
if (is.na(out)) out <- "_site"

apps <- list.dirs("apps", recursive = FALSE)
apps <- apps[file.exists(file.path(apps, "app.R")) |
             (file.exists(file.path(apps, "ui.R")) & file.exists(file.path(apps, "server.R")))]
if (length(apps) == 0) {
  message("No Shiny apps in apps/")
  quit(save = "no")
}
for (app in apps) {
  name <- basename(app)
  message("Exporting ", app, " -> ", out, "/apps/", name, "/")
  shinylive::export(app, out, subdir = file.path("apps", name), quiet = TRUE)
}
