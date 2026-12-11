# User interface for the "Sampling distributions from any shape" demo.
# The page text around the app (title, intro, how it works) is in
# src/_data/apps.yml. This file holds only the interactive parts.
# The drawing pad for "Draw your own" is in draw.js (plain JavaScript).

library(shiny)

fluidPage(
  includeCSS("draw.css"),
  includeScript("draw.js"),
  fluidRow(
    column(4,
      selectInput("dist", "Population distribution",
        choices = c("Normal" = "normal",
                    "Uniform" = "uniform",
                    "Positively skewed" = "pos",
                    "Negatively skewed" = "neg",
                    "Bimodal" = "bimodal",
                    "Draw your own" = "custom")),
      sliderInput("n", "Sample size (n): people in each sample",
                  min = 1, max = 100, value = 30, step = 1, ticks = FALSE),
      div(class = "sim-buttons",
        tags$p(class = "sim-label", "How many samples should we take?"),
        actionButton("go10", "10 samples"),
        actionButton("go100", "100 samples"),
        actionButton("go10000", "10,000 samples"),
        actionButton("goAll", "All three at once", class = "btn-all")
      ),
      div(class = "app-stats theory", uiOutput("theory"))
    ),
    column(8,
      conditionalPanel("input.dist != 'custom'",
        plotOutput("pop_plot", height = "260px")
      ),
      conditionalPanel("input.dist == 'custom'",
        div(class = "draw-wrap",
          tags$p(class = "draw-title", "Draw your population"),
          tags$canvas(id = "draw_pad", height = 260),
          div(class = "draw-tools",
            tags$button(type = "button", class = "btn draw-btn", id = "draw_smooth", "Smooth"),
            tags$button(type = "button", class = "btn draw-btn", id = "draw_clear", "Clear")
          )
        )
      ),
      uiOutput("samp_heading"),
      checkboxInput("zoom", "Zoom in on the sample means", value = FALSE),
      plotOutput("samp_plot", height = "auto"),
      tableOutput("results")
    )
  )
)
