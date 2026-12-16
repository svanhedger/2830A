# Type II errors and statistical power demo.
# The page text around the app (the cat video story, how it works, the
# takeaway) is in src/_data/apps.yml (the "Power" entry). This file holds only
# the interactive parts.
#
# The study: an independent-samples t-test (two-tailed, alpha = .05) comparing
# exam scores after cute cat videos vs. a documentary on 19th-century British
# tax law. Exam scores have a standard deviation of 10 points, so an effect
# size of d = 0.5 means the cat group scores 5 points higher on average.

library(shiny)

ALPHA  <- 0.05
SD     <- 10      # SD of exam scores (points)
BASE   <- 70      # average exam score in the tax law group
NAVY   <- "#0c0249"
RED    <- "#e31838"
GREY   <- "#8a8595"
XLIM   <- c(-16, 28)   # fixed x-axis (difference in points), so changes are easy to see

# Power of a two-tailed independent-samples t-test, n per group, effect size d.
power_for <- function(n, d) {
  df <- 2 * n - 2
  tcrit <- qt(1 - ALPHA / 2, df)
  ncp <- d * sqrt(n / 2)
  pt(-tcrit, df, ncp) + (1 - pt(tcrit, df, ncp))
}
pct <- function(x) paste0(round(100 * x), "%")

ui <- fluidPage(
  tags$style(HTML("
    .power-box{margin:6px 0 14px;padding:14px 16px;border-left:4px solid #e31838;background:#fbe9ec80}
    .power-num{font-family:'Iowan Old Style','Palatino Linotype',Palatino,Georgia,serif;font-size:44px;line-height:1.1;color:#0c0249;font-weight:700}
    .power-label{font-weight:700;color:#0c0249;font-size:15px;text-transform:uppercase;letter-spacing:.05em}
    .meter{position:relative;height:14px;background:#e9e2dc;border-radius:7px;margin:8px 0 4px;overflow:hidden}
    .meter span{display:block;height:100%;background:#e31838}
    .meter i{position:absolute;top:0;bottom:0;left:80%;border-left:2px dashed #0c0249}
    .meter-key{font-size:13px;color:#5f5a6a;margin-bottom:8px}
    .power-box p{margin:6px 0 0;font-size:16px}
    .run-row{display:flex;flex-wrap:wrap;gap:8px;margin:18px 0 8px}
    .run-row .btn{padding:10px 18px!important;font-size:17px!important}
    .run-row .btn-many{background:#0c0249!important;box-shadow:0 8px 20px -8px rgba(12,2,73,.6)!important}
    .result{margin:10px 0 6px;padding:12px 16px;border:3px solid #0c0249;background:#fff;font-size:16px}
    .result h4{margin:0 0 6px;font-size:20px}
    .result.hit h4{color:#0c0249}
    .result.miss h4{color:#e31838!important}
    .result p{margin:4px 0}
    .key{display:flex;flex-wrap:wrap;gap:6px 18px;font-size:14px;margin:8px 0 0;color:#221f2b}
    .key span{display:inline-flex;align-items:center;gap:6px}
    .key i{display:inline-block;width:22px;height:12px}
    .key i.line{height:0;border-top:3px solid}
    .hist-title{font-weight:700;color:#0c0249;margin:18px 0 4px;font-size:17px}
    .hist-note{font-size:14px;color:#5f5a6a;margin:2px 0 8px}
    .shiny-table,.shiny-table th,.shiny-table td{font-size:15px!important}
    .shiny-table{width:100%}
    #history{overflow-x:auto}
    @media (max-width:600px){.shiny-table th,.shiny-table td{font-size:13px!important;padding:4px 5px!important}}
    .btn.clear-btn{background:#fff!important;color:#0c0249!important;border:2px solid #0c0249!important;box-shadow:none!important;padding:4px 14px!important;font-size:14px!important}
  ")),
  fluidRow(
    column(4,
      sliderInput("n", "Participants per group (n)", min = 10, max = 200, value = 30, step = 10, ticks = FALSE),
      sliderInput("d", "Effect size (Cohen's d)", min = 0.2, max = 1.2, value = 0.5, step = 0.1, ticks = FALSE),
      uiOutput("effect_note"),
      div(class = "power-box", uiOutput("power"))
    ),
    column(8,
      plotOutput("dists", height = "400px"),
      uiOutput("key")
    )
  ),
  div(class = "run-row",
    actionButton("run1", "Run the Experiment!"),
    actionButton("run100", "Run it 100 times", class = "btn-many")
  ),
  uiOutput("result"),
  uiOutput("history_title"),
  tableOutput("history"),
  uiOutput("history_note"),
  actionButton("clear", "Start over", class = "clear-btn")
)

server <- function(input, output, session) {
  last <- reactiveVal(NULL)   # the most recent single experiment
  runs <- reactiveVal(data.frame(n = numeric(), d = numeric(), diff = numeric(), p = numeric()))

  # Simulate k experiments at the current settings. Returns their mean differences and p-values.
  simulate <- function(k) {
    n <- input$n; d <- input$d
    out <- lapply(seq_len(k), function(i) {
      cat <- rnorm(n, BASE + d * SD, SD)
      tax <- rnorm(n, BASE, SD)
      tt <- t.test(cat, tax, var.equal = TRUE)
      list(cat = mean(cat), tax = mean(tax), diff = mean(cat) - mean(tax), t = unname(tt$statistic), p = tt$p.value)
    })
    runs(rbind(runs(), data.frame(n = n, d = d, diff = sapply(out, `[[`, "diff"), p = sapply(out, `[[`, "p"))))
    out
  }
  observeEvent(input$run1, {
    r <- simulate(1)[[1]]
    last(c(r, n = input$n, d = input$d, many = FALSE))
  })
  observeEvent(input$run100, {
    r <- simulate(100)
    hits <- sum(sapply(r, function(x) x$p < ALPHA))
    last(list(many = TRUE, hits = hits, n = input$n, d = input$d))
  })
  observeEvent(input$clear, {
    last(NULL)
    runs(data.frame(n = numeric(), d = numeric(), diff = numeric(), p = numeric()))
  })
  # A new setting makes the last result out of date.
  observeEvent(list(input$n, input$d), last(NULL), ignoreInit = TRUE)

  output$effect_note <- renderUI({
    p(style = "font-size:15px;color:#5f5a6a;margin:-6px 0 12px",
      HTML(paste0("d = ", input$d, " means the cat video group scores <strong>",
                  input$d * SD, " points</strong> higher on average (exam scores have an SD of ", SD, " points).")))
  })

  output$power <- renderUI({
    pw <- power_for(input$n, input$d)
    tagList(
      div(class = "power-label", "Statistical power"),
      div(class = "power-num", pct(pw)),
      div(class = "meter", tags$span(style = paste0("width:", 100 * pw, "%")), tags$i()),
      div(class = "meter-key", "Dashed line: 80%, a common target for power"),
      p(HTML(paste0("If you run this experiment, you have a <strong>", pct(pw),
                    " chance</strong> of rejecting the null hypothesis (finding the cat video effect)."))),
      p(HTML(paste0("That leaves a <strong>", pct(1 - pw), " chance</strong> of a Type II error (β): ",
                    "concluding there's no effect when there really is one.")))
    )
  })

  output$dists <- renderPlot({
    n <- input$n; d <- input$d
    df <- 2 * n - 2
    se <- SD * sqrt(2 / n)                 # standard error of the difference, in points
    tcrit <- qt(1 - ALPHA / 2, df)
    crit <- tcrit * se
    x <- seq(XLIM[1], XLIM[2], length.out = 800)
    h0 <- dt(x / se, df) / se
    # (the noncentral t can warn about precision far out in its tails, where it is ~0 anyway)
    h1 <- suppressWarnings(dt(x / se, df, ncp = d * sqrt(n / 2))) / se
    h1[!is.finite(h1)] <- 0
    top <- max(h0, h1) * 1.3
    w <- session$clientData$output_dists_width
    narrow <- !is.null(w) && w > 0 && w < 600
    par(mar = c(if (narrow) 5.5 else 4.5, 1, 1, 1), family = "sans", cex = 1)
    plot(NA, xlim = XLIM, ylim = c(0, top), xaxs = "i", yaxs = "i", axes = FALSE, xlab = "", ylab = "")
    mtext(if (narrow) "Difference in average exam score\n(cat videos − tax law), in points"
          else "Difference in average exam score (cat videos − tax law), in points",
          side = 1, line = if (narrow) 4.2 else 3)
    axis(1, at = seq(-15, 25, 5))
    shade <- function(keep, y, col) polygon(c(x[keep][1], x[keep], tail(x[keep], 1)), c(0, y[keep], 0), col = col, border = NA)
    # power: the part of the "real effect" distribution beyond the critical values
    shade(x >= crit, h1, adjustcolor(RED, 0.55))
    shade(x <= -crit, h1, adjustcolor(RED, 0.55))
    # beta: the part of the "real effect" distribution that would NOT be significant
    shade(x > -crit & x < crit, h1, adjustcolor(GREY, 0.35))
    # alpha: the tails of the null distribution
    shade(x >= crit, h0, adjustcolor(NAVY, 0.45))
    shade(x <= -crit, h0, adjustcolor(NAVY, 0.45))
    lines(x, h0, col = NAVY, lwd = 2.5)
    lines(x, h1, col = RED, lwd = 2.5)
    abline(v = c(-crit, crit), lty = 2, col = "grey30")
    text(crit, top * 0.97, "critical value", pos = 4, cex = 0.85, col = "grey30", offset = 0.3)
    lr <- last()
    if (!is.null(lr) && !isTRUE(lr$many)) {
      arrows(lr$diff, top * 0.84, lr$diff, 0, length = 0.1, lwd = 2.5, col = "#221f2b")
      text(lr$diff, top * 0.85, "your result", pos = 3, cex = 0.9, font = 2, col = "#221f2b")
    }
  })

  output$key <- renderUI({
    pw <- power_for(input$n, input$d)
    sw <- function(style, label) tags$span(tags$i(style = style), label)
    div(class = "key",
      sw("border-top:3px solid #0c0249;height:0", "If there were no effect (the null hypothesis)"),
      sw("border-top:3px solid #e31838;height:0", "The real effect (cat videos help)"),
      sw("background:rgba(227,24,56,.55)", paste0("Power (1 \u2212 \u03b2): ", pct(pw))),
      sw("background:rgba(138,133,149,.35)", paste0("Type II error (\u03b2): ", pct(1 - pw))),
      sw("background:rgba(12,2,73,.45)", "Type I error (\u03b1): 5%")
    )
  })

  output$result <- renderUI({
    lr <- last()
    if (is.null(lr)) return(NULL)
    if (isTRUE(lr$many)) {
      return(div(class = "result hit",
        h4(paste0("100 experiments: ", lr$hits, " rejected the null hypothesis")),
        p(paste0("That's ", lr$hits, "% of the experiments, and ", 100 - lr$hits,
                 " Type II errors. Power said to expect about ", pct(power_for(lr$n, lr$d)), ".")))
      )
    }
    sig <- lr$p < ALPHA
    right_way <- lr$diff > 0
    pval <- if (lr$p < .001) "p < .001" else paste0("p = ", sub("^0", "", formatC(lr$p, format = "f", digits = 3)))
    details <- p(sprintf("Cat videos: %.1f  ·  Tax law: %.1f  ·  Difference: %+.1f points  ·  t(%d) = %.2f, %s",
                         lr$cat, lr$tax, lr$diff, 2 * lr$n - 2, lr$t, pval))
    if (sig && right_way) {
      div(class = "result hit", h4("You rejected the null hypothesis!"), details,
          p("The difference was big enough to be statistically significant. Since the cat video effect is real, this is the correct decision."))
    } else if (sig) {
      div(class = "result miss", h4("You rejected the null hypothesis, but in the wrong direction"), details,
          p("By chance, the tax law group did significantly better. This is very rare, and it gets the direction of the real effect (cat videos help) backwards."))
    } else {
      div(class = "result miss", h4("You failed to reject the null hypothesis: a Type II error"), details,
          p("The cat video effect is real, but this sample's difference wasn't big enough to reach significance. You missed it."))
    }
  })

  output$history_title <- renderUI({
    if (nrow(runs()) == 0) return(NULL)
    p(class = "hist-title", "Your experiments so far")
  })
  output$history <- renderTable({
    r <- runs()
    req(nrow(r) > 0)
    r$hit <- r$p < ALPHA
    key <- paste(r$n, r$d)
    keys <- unique(key)
    do.call(rbind, lapply(keys, function(k) {
      s <- r[key == k, ]
      data.frame(
        "n per group" = as.character(s$n[1]),
        "Effect size (d)" = formatC(s$d[1], format = "f", digits = 1),
        "Experiments" = as.character(nrow(s)),
        "Rejected the null" = as.character(sum(s$hit)),
        "Type II errors" = as.character(nrow(s) - sum(s$hit)),
        "% rejected" = pct(mean(s$hit)),
        "Power" = pct(power_for(s$n[1], s$d[1])),
        check.names = FALSE)
    }))
  }, striped = TRUE, align = "rrrrrrr")
  output$history_note <- renderUI({
    if (nrow(runs()) == 0) return(NULL)
    p(class = "hist-note", "One row per combination of settings. The more experiments you run, the closer \"% rejected\" should get to the power.")
  })
}

shinyApp(ui, server)
