# Export every Shiny app in apps/ to a static Shinylive version in _site/.
# apps/<Name>/ (with app.R, or ui.R + server.R) is published at
# svanhedger.github.io/2830A/<Name>/. The apps run R in the visitor's browser
# (webR), so no Shiny server is needed.
# Run after Eleventy has built _site/:  Rscript scripts/export-apps.R

apps <- list.dirs("apps", recursive = FALSE)
apps <- apps[file.exists(file.path(apps, "app.R")) |
             (file.exists(file.path(apps, "ui.R")) & file.exists(file.path(apps, "server.R")))]
if (length(apps) == 0) {
  message("No Shiny apps in apps/")
  quit(save = "no")
}
for (app in apps) {
  name <- basename(app)
  message("Exporting ", app, " -> _site/", name, "/")
  shinylive::export(app, "_site", subdir = name, quiet = TRUE)
}
