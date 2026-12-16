# Preview the whole 2830A site on your own computer, Shiny apps included,
# exactly as it will look once pushed (but at http://127.0.0.1:8000/ instead
# of svanhedger.github.io/2830A/).
#
# In RStudio: open the 2830A folder (or set it as the working directory), then
#   source("scripts/preview.R")
# A browser tab opens. To stop the preview, press the red Stop sign in the
# Console (or Esc). Run it again after every change.
#
# Needs: Node.js (nodejs.org, LTS) and these R packages, installed once with
#   install.packages(c("shinylive", "httpuv", "yaml"))
#
# Only want to try the app itself (no page text around it)? Faster:
#   shiny::runApp("apps/Sampling")

if (!file.exists("eleventy.config.js"))
  stop("Run this from the 2830A folder: in RStudio, Session > Set Working Directory > Choose Directory...")
for (pkg in c("shinylive", "httpuv"))
  if (!requireNamespace(pkg, quietly = TRUE))
    stop('Install the "', pkg, '" package first: install.packages(c("shinylive", "httpuv", "yaml"))')

win <- .Platform$OS.type == "windows"
npm <- if (win) "npm.cmd" else "npm"
npx <- if (win) "npx.cmd" else "npx"
if (Sys.which(npx) == "") stop("Node.js isn't installed (or RStudio needs a restart after installing it). Get it from https://nodejs.org")

if (!dir.exists("node_modules")) {
  message("Installing the site builder (first time only)...")
  if (system2(npm, "ci") != 0) stop("npm ci failed")
}

out <- "_preview"
unlink(out, recursive = TRUE)
message("Building the pages...")
Sys.setenv(PREVIEW = "1")   # build for http://127.0.0.1:8000/ rather than /2830A/
status <- system2(npx, c("@11ty/eleventy", "--quiet", paste0("--output=", out)))
Sys.unsetenv("PREVIEW")
if (status != 0) stop("The page build failed: see the message above.")

message("Exporting the Shiny apps (the first time downloads Shinylive, about a minute)...")
rscript <- file.path(R.home("bin"), if (win) "Rscript.exe" else "Rscript")
if (system2(rscript, c("scripts/export-apps.R", out)) != 0) stop("Exporting the apps failed: see the message above.")

message("\nPreview running at http://127.0.0.1:8000/  (the new demo: http://127.0.0.1:8000/Sampling/)")
message("Press Esc (or the red Stop sign) in the Console to stop it.")
httpuv::runStaticServer(out, port = 8000, browse = TRUE)
