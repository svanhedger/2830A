# Skittles sampling demo, Part 2: scooping from the party bowl (biased sampling).
# The page text around the app is in src/_data/apps.yml (the "Skittles" entry).
# apps/SkittlesPack/app.R is the same app with a different SETTINGS block:
# if you change the code below the settings, change it in both.

library(shiny)

# ---- SETTINGS --------------------------------------------------------------
SETTINGS <- list(
  thing  = "scoop",                                 # what one sample is called
  things = "scoops",
  sizes  = c(10, 40, 200, 1000),
  labels = c("Scoop 10", "Scoop 40", "Scoop 200", "Scoop 1,000"),
  prompt = "Scoop some Skittles off the top of the bowl:",
  taken  = "Scoops",                           # tally column heading
  pop_title = "The bowl when it was filled",
  # Chance that each Skittle in the scoop is each colour, for each scoop size.
  # Biased sampling: partygoers have been avoiding green, so the top of the bowl
  # has extra green. Bigger scoops reach deeper, so the bias shrinks but never
  # goes away.
  probs = list(
    "10"   = c(red = .10, purple = .20, orange = .20, yellow = .10, green = .40),
    "40"   = c(red = .12, purple = .20, orange = .20, yellow = .12, green = .36),
    "200"  = c(red = .14, purple = .20, orange = .20, yellow = .14, green = .32),
    "1000" = c(red = .17, purple = .20, orange = .20, yellow = .17, green = .26)
  )
)
# ---------------------------------------------------------------------------

COLOURS <- c(red = "#d7263d", purple = "#5b2a86", orange = "#f28c28",
             yellow = "#f6d02f", green = "#3cae3f")
POP <- rep(20, 5)   # the population: 20% of each colour
NAVY <- "#0c0249"
fmt <- function(x) format(x, big.mark = ",")

ui <- fluidPage(
  tags$style(HTML("
    .pick-label{font-weight:700;margin:0 0 8px}
    .picks{display:flex;flex-wrap:wrap;gap:8px;margin-bottom:16px}
    .picks .btn{padding:8px 16px!important;font-size:16px!important}
    .count-line{font-size:16px;margin:4px 0 0;color:#5f5a6a}
    .candy-title{font-weight:700;color:#0c0249;margin:18px 0 4px;font-size:17px}
    .shiny-table,.shiny-table th,.shiny-table td{font-size:15px!important}
    .shiny-table{width:100%}
    .dot{display:inline-block;width:11px;height:11px;border-radius:50%;margin-right:5px;vertical-align:-1px;border:1px solid rgba(0,0,0,.25)}
    #tally{overflow-x:auto}
    #tally th{white-space:nowrap}
    @media (max-width:600px){.shiny-table th,.shiny-table td{font-size:13px!important;padding:4px 5px!important}.dot{width:9px;height:9px;margin-right:3px}}
    .tally-note{font-size:14px;color:#5f5a6a;margin:2px 0 8px}
    .btn.clear-btn{background:#fff!important;color:#0c0249!important;border:2px solid #0c0249!important;box-shadow:none!important;padding:4px 14px!important;font-size:14px!important}
  ")),
  p(class = "pick-label", SETTINGS$prompt),
  div(class = "picks",
    lapply(seq_along(SETTINGS$sizes), function(i)
      actionButton(paste0("take", i), SETTINGS$labels[i]))
  ),
  plotOutput("bars", height = "auto"),
  uiOutput("candy_title"),
  plotOutput("candy", height = "auto"),
  uiOutput("tally_title"),
  tableOutput("tally"),
  uiOutput("tally_note"),
  actionButton("clear", "Start over", class = "clear-btn")
)

server <- function(input, output, session) {
  current <- reactiveVal(NULL)   # the most recent sample: n and the colour of each Skittle
  empty_history <- function() data.frame(n = numeric(), red = numeric(), purple = numeric(),
                                         orange = numeric(), yellow = numeric(), green = numeric())
  history <- reactiveVal(empty_history())   # one row per sample: n and the % of each colour

  take <- function(n) {
    p <- SETTINGS$probs[[as.character(n)]]
    x <- factor(sample(names(COLOURS), n, replace = TRUE, prob = p), levels = names(COLOURS))
    pct <- 100 * as.vector(table(x)) / n
    current(list(n = n, x = x))
    history(rbind(history(), data.frame(n = n, as.list(setNames(pct, names(COLOURS))))))
  }
  lapply(seq_along(SETTINGS$sizes), function(i)
    observeEvent(input[[paste0("take", i)]], take(SETTINGS$sizes[i])))
  observeEvent(input$clear, {
    current(NULL)
    history(empty_history())
  })

  narrow <- reactive({
    w <- session$clientData$output_bars_width
    !is.null(w) && w > 0 && w < 600
  })

  output$bars <- renderPlot({
    cur <- current()
    counts <- if (is.null(cur)) rep(0, 5) else as.vector(table(cur$x))
    pct <- if (is.null(cur)) rep(0, 5) else 100 * counts / cur$n
    top <- max(50, ceiling((max(pct) + 12) / 10) * 10)
    # side by side on a wide screen, one above the other on a phone
    par(mfrow = if (narrow()) c(2, 1) else c(1, 2), mar = c(3, 4.5, 3.5, 1), family = "sans", cex = 1)
    bar <- function(values, title, sub, labels) {
      b <- barplot(values, col = COLOURS, border = NA, ylim = c(0, top), names.arg = names(COLOURS),
                   axes = FALSE, main = "", cex.names = if (narrow()) 0.75 else 0.95)
      axis(2, at = seq(0, top, 10), labels = paste0(seq(0, top, 10), "%"), las = 1, cex.axis = 0.9)
      abline(h = 20, lty = 2, col = "grey40")
      mtext(title, side = 3, line = 1.8, font = 2, col = NAVY)
      mtext(sub, side = 3, line = 0.5, cex = 0.9, col = "grey30")
      if (!is.null(labels)) {
        show <- values > 0
        text(b[show], values[show] + top * 0.06, labels[show], font = 2, col = NAVY, cex = 0.85)
      }
    }
    bar(POP, SETTINGS$pop_title, "20% of each colour", NULL)
    if (is.null(cur)) {
      bar(rep(0, 5), paste0("Your ", SETTINGS$thing), "nothing yet", NULL)
      text(3, top / 2, paste0("Pick a ", SETTINGS$thing, " above"), col = "grey40")
    } else {
      bar(pct, paste0("Your ", SETTINGS$thing), paste0("n = ", fmt(cur$n)),
          paste0(round(pct), "%\n(", counts, ")"))
    }
  }, height = function() if (narrow()) 600 else 330)

  output$candy_title <- renderUI({
    cur <- current()
    if (is.null(cur)) return(NULL)
    p(class = "candy-title", paste0("What was in your ", SETTINGS$thing, " (", fmt(cur$n), " Skittles, sorted by colour)"))
  })

  # Each Skittle as a dot, sorted by colour.
  cols_for <- function(n) c("10" = 10, "40" = 20, "200" = 40, "1000" = 50)[[as.character(n)]]
  output$candy <- renderPlot({
    cur <- current()
    req(cur)
    k <- cols_for(cur$n); rows <- ceiling(cur$n / k)
    x <- sort(cur$x)
    i <- seq_along(x) - 1
    par(mar = c(0, 0, 0, 0))
    plot(NA, xlim = c(0.4, k + 0.6), ylim = c(rows + 0.6, 0.4), asp = 1, axes = FALSE, xlab = "", ylab = "")
    symbols(i %% k + 1, i %/% k + 1, circles = rep(0.42, length(x)), inches = FALSE,
            bg = COLOURS[as.character(x)], fg = adjustcolor("black", 0.25), add = TRUE)
  }, height = function() {
    cur <- current()
    if (is.null(cur)) return(1)
    w <- session$clientData$output_candy_width
    if (is.null(w) || w == 0) w <- 800
    k <- cols_for(cur$n)
    min(560, max(70, ceiling(w / k * ceiling(cur$n / k) + 8)))
  })

  output$tally_title <- renderUI({
    if (nrow(history()) == 0) return(NULL)
    p(class = "candy-title", paste0("All your ", SETTINGS$things, " so far"))
  })
  # Average % of each colour, for each sample size. Column headings get a coloured dot.
  output$tally <- renderTable({
    h <- history()
    req(nrow(h) > 0)
    rows <- lapply(SETTINGS$sizes[SETTINGS$sizes %in% h$n], function(n) {
      s <- h[h$n == n, , drop = FALSE]
      cbind(data.frame(a = fmt(n), b = nrow(s)),
            as.data.frame(as.list(setNames(sprintf("%.1f%%", colMeans(s[names(COLOURS)])), names(COLOURS)))))
    })
    out <- do.call(rbind, rows)
    names(out) <- c("Size (n)", SETTINGS$taken,
                    paste0("<span class='dot' style='background:", COLOURS, "'></span>",
                           tools::toTitleCase(names(COLOURS))))
    out
  }, striped = TRUE, align = "lrrrrrr", sanitize.text.function = function(x) x)
  output$tally_note <- renderUI({
    if (nrow(history()) == 0) return(NULL)
    p(class = "tally-note", paste0("Average % of each colour, over all your ", SETTINGS$things,
                                   " of that size. The population has 20% of each colour."))
  })
}

shinyApp(ui, server)
