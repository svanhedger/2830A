# Server logic for the "Sampling distributions from any shape" demo.
# Every population lives between 0 and 20. Each one is stored as bars (bins)
# with a height; sampling picks a bar in proportion to its height, then a
# random spot inside that bar. The population mean and SD below are worked out
# exactly from those bars, so they match what the simulation samples from.

library(shiny)

XMAX <- 20
NAVY <- "#0c0249"
RED  <- "#e31838"
SAMPLE_COUNTS <- c(10, 100, 10000)

# The five fixed populations, as 2,000 thin bars (0.01 wide) from 0 to 20.
grid_edges <- seq(0, XMAX, length.out = 2001)
grid_mids  <- (head(grid_edges, -1) + tail(grid_edges, -1)) / 2
shapes <- list(
  normal  = list(label = "Normal",            w = dnorm(grid_mids, 10, 3)),
  uniform = list(label = "Uniform",           w = rep(1, length(grid_mids))),
  pos     = list(label = "Positively skewed", w = dbeta(grid_mids / XMAX, 2, 6)),
  neg     = list(label = "Negatively skewed", w = dbeta(grid_mids / XMAX, 6, 2)),
  bimodal = list(label = "Bimodal",           w = 0.5 * dnorm(grid_mids, 6, 1.8) +
                                                  0.5 * dnorm(grid_mids, 14, 1.8))
)

# A population from bar edges and heights: probabilities, mean and SD.
make_pop <- function(label, edges, w) {
  p <- w / sum(w)
  mids <- (head(edges, -1) + tail(edges, -1)) / 2
  width <- diff(edges)
  mu <- sum(p * mids)
  sigma <- sqrt(sum(p * (mids^2 + width^2 / 12)) - mu^2)
  list(label = label, edges = edges, p = p, mu = mu, sigma = sigma)
}

# Take `reps` random samples of size n; return the mean of each one.
sample_means <- function(pop, n, reps) {
  k <- n * reps
  # pick a bar for each draw: findInterval on the running total is fast, even for 1,000,000 draws
  bar <- findInterval(runif(k), cumsum(pop$p), rightmost.closed = TRUE) + 1
  bar <- pmin(bar, length(pop$p))
  x <- pop$edges[bar] + runif(k) * diff(pop$edges)[bar]
  rowMeans(matrix(x, nrow = reps))
}

# A histogram bar width that suits the expected spread of the sample means.
nice_width <- function(se) {
  steps <- c(0.01, 0.02, 0.05, 0.1, 0.2, 0.25, 0.5, 1)
  ok <- steps[steps <= se / 3]
  if (length(ok)) max(ok) else 0.01
}

f2 <- function(x) formatC(x, format = "f", digits = 2)
f3 <- function(x) formatC(x, format = "f", digits = 3)

function(input, output, session) {

  pop <- reactive({
    if (input$dist == "custom") {
      h <- unlist(input$custom_shape)
      validate(need(length(h) == 40 && sum(h) > 0,
                    "Draw a population on the pad above to get started."))
      make_pop("Your drawing", seq(0, XMAX, length.out = 41), h)
    } else {
      s <- shapes[[input$dist]]
      make_pop(s$label, grid_edges, s$w)
    }
  })

  # Simulation results. Changing the population or the sample size clears them,
  # so the numbers on screen always belong to the current settings.
  runs <- reactiveVal(NULL)
  observeEvent(list(input$dist, input$n, input$custom_shape), runs(NULL))

  simulate <- function(counts) {
    p <- pop()
    runs(lapply(counts, function(r) list(reps = r, means = sample_means(p, input$n, r))))
  }
  observeEvent(input$go10,    simulate(10))
  observeEvent(input$go100,   simulate(100))
  observeEvent(input$go10000, simulate(10000))
  observeEvent(input$goAll,   simulate(SAMPLE_COUNTS))

  output$pop_plot <- renderPlot({
    p <- pop()
    mids <- (head(p$edges, -1) + tail(p$edges, -1)) / 2
    dens <- p$p / diff(p$edges)
    par(mar = c(4, 1, 3, 1), family = "sans")
    plot(NA, xlim = c(0, XMAX), ylim = c(0, max(dens) * 1.15), xaxs = "i", yaxs = "i",
         axes = FALSE, xlab = "Value", ylab = "",
         main = paste0("Population: ", p$label, "   (μ = ", f2(p$mu), ", σ = ", f2(p$sigma), ")"),
         col.main = NAVY, font.main = 2, cex.main = 1.05)
    polygon(c(0, mids, XMAX), c(0, dens, 0), col = adjustcolor(NAVY, 0.85), border = NAVY)
    abline(v = p$mu, col = RED, lwd = 2, lty = 2)
    axis(1, at = seq(0, XMAX, 5))
  })

  output$theory <- renderUI({
    p <- pop()
    se <- p$sigma / sqrt(input$n)
    tagList(
      tags$p(tags$strong("What should we expect?")),
      tags$p(HTML(paste0(" This population has a mean (μ) of:</br><strong>", f2(p$mu),
                         "</strong></br>and a standard deviation (σ) of:</br><strong>", f2(p$sigma), "</strong>."))),
      tags$ul(
        tags$li(HTML(paste0("The mean of the sampling distribution should equal the population mean. ",
                            "So the expected mean of your sample means is <strong>", f2(p$mu), "</strong>."))),
        tags$li(HTML(paste0("The standard deviation of the sampling distribution (the <em>standard error</em>) ",
                            "should be σ divided by the square root of the sample size: ",
                            f2(p$sigma), " / √", input$n, " = <strong>", f3(se), "</strong>.")))
      ),
      tags$p("The more samples you take, the closer your results should get to these numbers, ",
             "and the more your histogram should look like a normal (bell-shaped) curve ",
             "(assuming you selected a sufficiently large sample size).")
    )
  })

  output$samp_heading <- renderUI({
    r <- runs()
    if (is.null(r)) return(tags$p(class = "samp-heading",
      "Sampling distribution: pick how many samples to take."))
    tagList(
      tags$p(class = "samp-heading", paste0("Sampling distribution of the mean (n = ", input$n,
                                            " per sample)")),
      tags$p(class = "samp-key", HTML(paste0(
        "<span class='key-curve'></span> the normal curve the central limit theorem predicts, ",
        "centred on μ with a standard error of σ / √n. ",
        "<span class='key-mu'></span> the population mean (μ).")))
    )
  })

  output$samp_plot <- renderPlot({
    r <- runs()
    req(r)
    p <- pop()
    se <- p$sigma / sqrt(input$n)
    w <- nice_width(se)
    xlim <- if (isTRUE(input$zoom)) c(max(0, p$mu - 4.5 * se), min(XMAX, p$mu + 4.5 * se)) else c(0, XMAX)
    par(mfrow = c(length(r), 1), mar = c(4, 4.5, 2.5, 1), family = "sans", cex = 1)
    for (run in r) {
      breaks <- seq(0, XMAX + w, by = w)
      hst <- hist(run$means, breaks = breaks, plot = FALSE)
      xs <- seq(xlim[1], xlim[2], length.out = 400)
      curve_y <- dnorm(xs, p$mu, se) * run$reps * w   # expected counts per bar
      plot(hst, col = adjustcolor(NAVY, 0.8), border = "white", xlim = xlim,
           ylim = c(0, max(hst$counts, curve_y) * 1.1), xaxs = "i", yaxs = "i",
           main = paste0(format(run$reps, big.mark = ","), " samples"),
           col.main = NAVY, cex.main = 1.05, xlab = "Sample mean", ylab = "Number of samples", las = 1)
      lines(xs, curve_y, col = RED, lwd = 2.5)
      abline(v = p$mu, col = RED, lwd = 1.5, lty = 2)
      box(bty = "l")
    }
  }, height = function() if (is.null(runs())) 1 else 230 * length(runs()) + 30)

  output$results <- renderTable({
    r <- runs()
    req(r)
    p <- pop()
    se <- p$sigma / sqrt(input$n)
    data.frame(
      "Samples taken" = format(sapply(r, `[[`, "reps"), big.mark = ","),
      "Mean of the sample means" = f2(sapply(r, function(x) mean(x$means))),
      "Expected mean" = f2(p$mu),
      "Standard error (SD of the sample means)" = f3(sapply(r, function(x) if (x$reps > 1) sd(x$means) else NA)),
      "Expected standard error" = f3(se),
      check.names = FALSE
    )
  }, striped = TRUE, align = "r")
}
