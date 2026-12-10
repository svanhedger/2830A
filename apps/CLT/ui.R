# User interface for the CLT "Mystery Distribution" demo.
# The page text around the app (title, story, how it works, the reveal) is in
# src/_data/apps.yml. This file holds only the interactive parts.

library(shiny)

fluidPage(
  actionButton(inputId = "myButton", label = "Generate a random sample (n = 30)"),
  div(class = "app-stats",
    textOutput("randomSample"),
    textOutput("clickCounter"),
    textOutput("current_mean_sample_dist"),
    textOutput("current_se_sample_dist")
  ),
  plotOutput("sample_dist_hist")
)
