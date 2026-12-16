# Random assignment demo: nine ways of assigning a class to a tutoring
# condition (weekly tutoring at a cat café) or a control condition.
#
# The page text around the app (the study, how it works, the takeaway) is in
# src/_data/apps.yml (the "Assignment" entry). The nine strategies and their
# reveal text are in strategies.yml in this folder.
#
# Every student in the simulated class has traits that the strategies can
# (accidentally) sort on. Some of them affect final grades:
#   previous grades (strongly), growth mindset (+4 points), hours of sleep
#   (+2 points per hour; never measured), and liking cats, which makes the
#   cat café tutoring work better (+4 points on top of the tutoring itself).
# Tutoring itself adds +3 points. So the true effect of tutoring for a class
# is 3 + 4 x (share of the class who like cats): about +5 points.

library(shiny)

N <- 60
NAVY <- "#0c0249"; RED <- "#e31838"
STRATS <- yaml::read_yaml("strategies.yml")
IDS <- sapply(STRATS, `[[`, "id")
names(STRATS) <- IDS
TIER_COL <- c(good = "#2e7d32", meh = "#b26a00", bad = "#e31838")

# ---- the simulated class -----------------------------------------------------
new_class <- function() {
  prior <- pmin(98, pmax(45, rnorm(N, 72, 9)))          # grades in previous courses
  seat_score <- prior + rnorm(N, 0, 7)                  # keen students sit near the front
  seat <- rank(-seat_score)                             # seat 1 = front left ... 60 = back right
  d <- data.frame(
    prior = prior,
    seat = seat,
    front = seat <= N / 2,
    volunteer = runif(N) < plogis((prior - 72) / 5 - 0.4),
    cats = runif(N) < 0.5,
    growth = runif(N) < plogis((prior - 72) / 15),
    woman = runif(N) < 0.55,
    international = runif(N) < 0.2,
    arrival = rank(-(0.3 * prior + rnorm(N, 0, 10))),    # earlier = slightly keener
    sleep = rnorm(N, 7, 1)
  )
  base <- 14 + 0.8 * d$prior + 4 * d$growth + 2 * (d$sleep - 7) + rnorm(N, 0, 5)
  d$y0 <- pmin(100, base)                                # final grade without tutoring
  d$y1 <- pmin(100, base + 3 + 4 * d$cats)               # ... with tutoring
  d
}

# TRUE = tutoring group
assign_by <- function(id, d) {
  switch(id,
    seat = d$front,
    volunteer = d$volunteer,
    cats = d$cats,
    mindset = d$growth,
    gender = d$woman,
    international = d$international,
    coin = runif(nrow(d)) < 0.5,
    alternate = d$arrival %% 2 == 0,
    deck = sample(rep(c(TRUE, FALSE), length.out = nrow(d))))
}

run_study <- function(id, d) {
  t <- assign_by(id, d)
  y <- ifelse(t, d$y1, d$y0)
  est <- if (any(t) && any(!t)) mean(y[t]) - mean(y[!t]) else NA
  list(t = t, y = y, est = est, truth = mean(d$y1 - d$y0))
}

pp <- function(x) paste0(round(100 * mean(x)), "%")
f1 <- function(x) formatC(x, format = "f", digits = 1)
signed <- function(x) paste0(ifelse(x >= 0, "+", "−"), f1(abs(x)))

# Balance check: each trait in each group, flagged when the groups differ a lot
# (a standardized difference above 0.5).
balance <- function(d, t) {
  rows <- list(
    list("Grade in previous courses (average)", d$prior, FALSE),
    list("Sit in the front half", d$front, TRUE),
    list("Volunteered for extra sessions", d$volunteer, TRUE),
    list("Like cats", d$cats, TRUE),
    list("Growth mindset", d$growth, TRUE),
    list("Women", d$woman, TRUE),
    list("International students", d$international, TRUE),
    list("Hours of sleep (never measured!)", d$sleep, FALSE)
  )
  out <- lapply(rows, function(r) {
    x <- r[[2]]; a <- x[t]; b <- x[!t]
    sdp <- if (r[[3]]) sqrt(mean(x) * (1 - mean(x))) else sd(x)
    smd <- if (length(a) && length(b) && sdp > 0) abs(mean(a) - mean(b)) / sdp else 0
    fmt <- function(v) if (!length(v)) "–" else if (r[[3]]) pp(v) else f1(mean(v))
    data.frame(Trait = r[[1]], Tutoring = fmt(a), Control = fmt(b),
               Check = if (smd > 0.5) "<span class='flag'>Unbalanced</span>" else "<span class='ok'>OK</span>",
               check.names = FALSE)
  })
  rbind(data.frame(Trait = "Number of students", Tutoring = as.character(sum(t)),
                   Control = as.character(sum(!t)),
                   Check = if (abs(sum(t) - sum(!t)) > 10) "<span class='flag'>Uneven</span>" else "<span class='ok'>OK</span>"),
        do.call(rbind, out))
}

# ---- user interface -------------------------------------------------------------
ui <- fluidPage(
  tags$style(HTML("
    .step{font-weight:700;color:#0c0249;font-size:19px;margin:6px 0 8px;font-family:'Iowan Old Style','Palatino Linotype',Palatino,Georgia,serif}
    #strategy .radio{margin:0 0 6px}
    #strategy .radio label{display:block;padding:8px 12px;border:1px solid #e9e2dc;border-radius:8px;font-size:16px;cursor:pointer}
    #strategy .radio label:has(input:checked){border:2px solid #0c0249;background:#fbe9ec80}
    .predict{margin:14px 0;padding:14px 16px;border-left:4px solid #e31838;background:#fbe9ec80}
    .predict p{margin:0 0 10px;font-size:17px}
    .predict .btn{margin:0 6px 6px 0;padding:8px 18px!important;font-size:16px!important}
    .estimate{font-size:18px;margin:8px 0 4px}
    .estimate strong{color:#0c0249}
    .reveal-box{margin:14px 0;padding:14px 18px;border:3px solid #0c0249;background:#fff}
    .badge-v{display:inline-block;color:#fff;font-weight:700;border-radius:999px;padding:3px 14px;font-size:15px;margin-right:10px}
    .you{font-size:15px;color:#5f5a6a}
    .reveal-box p{font-size:16px;margin:8px 0 0}
    .sub{font-weight:700;color:#0c0249;margin:18px 0 4px;font-size:17px}
    .note{font-size:14px;color:#5f5a6a;margin:2px 0 8px}
    .flag{color:#e31838;font-weight:700}
    .ok{color:#2e7d32}
    .shiny-table,.shiny-table th,.shiny-table td{font-size:15px!important}
    .shiny-table{width:100%}
    #balance,#scores{overflow-x:auto}
    @media (max-width:600px){.shiny-table th,.shiny-table td{font-size:13px!important;padding:4px 5px!important}}
    .run-row{display:flex;flex-wrap:wrap;gap:8px;margin:10px 0}
    .run-row .btn{padding:8px 16px!important;font-size:16px!important}
    .btn.plain{background:#fff!important;color:#0c0249!important;border:2px solid #0c0249!important;box-shadow:none!important}
  ")),
  p(class = "step", "1. Pick a way to assign students to the two conditions"),
  radioButtons("strategy", NULL, width = "100%",
               choiceNames = unname(sapply(STRATS, `[[`, "label")), choiceValues = IDS, selected = character(0)),
  uiOutput("predict"),
  uiOutput("results")
)

# ---- server ---------------------------------------------------------------------
server <- function(input, output, session) {
  klass <- reactiveVal(new_class())
  predictions <- reactiveValues()
  many <- reactiveVal(NULL)                      # results of "run 100 times"
  study <- reactive({
    req(input$strategy)
    input$again                                  # re-run when asked
    run_study(input$strategy, klass())
  })
  observeEvent(input$new_class, klass(new_class()))
  observeEvent(list(input$strategy, input$new_class), many(NULL))

  for (choice in c("good", "problems", "bad")) local({
    ch <- choice
    observeEvent(input[[paste0("pred_", ch)]], predictions[[input$strategy]] <- ch)
  })
  predicted <- reactive({ req(input$strategy); predictions[[input$strategy]] })

  output$predict <- renderUI({
    req(input$strategy)
    if (!is.null(predicted())) return(NULL)
    div(class = "predict",
      p(class = "step", style = "margin-top:0", "2. Predict before you look"),
      p("Is this a good way to assign students to the tutoring and control conditions?"),
      actionButton("pred_good", "Good"),
      actionButton("pred_problems", "Has problems"),
      actionButton("pred_bad", "Bad"))
  })

  output$results <- renderUI({
    req(input$strategy, predicted())
    tagList(
      p(class = "step", "3. Here's what happened"),
      fluidRow(
        column(5, plotOutput("seats", height = "300px")),
        column(7, plotOutput("grades", height = "300px"))
      ),
      uiOutput("estimate"),
      div(class = "run-row",
        actionButton("again", "Assign this class again", class = "plain"),
        actionButton("new_class", "Try a new class", class = "plain")),
      uiOutput("reveal"),
      p(class = "sub", "Balance check: how the two groups compare"),
      tableOutput("balance"),
      p(class = "note", "\"Unbalanced\" means the groups differ by a lot (more than half a standard deviation). Random assignment can be unlucky now and then, but it never favors one group on purpose."),
      p(class = "sub", "Run this strategy 100 times"),
      p(class = "note", "Each run uses a new class. A good strategy's estimates scatter around the true effect; a biased one misses in the same direction again and again."),
      div(class = "run-row", actionButton("run100", "Run it 100 times")),
      plotOutput("many_plot", height = "auto"),
      uiOutput("many_note"),
      uiOutput("scores_block")
    )
  })

  # Seating chart: 6 rows of 10, front row at the top.
  output$seats <- renderPlot({
    s <- study(); d <- klass()
    col <- ifelse(s$t, RED, NAVY)
    x <- (d$seat - 1) %% 10 + 1; y <- (d$seat - 1) %/% 10 + 1
    par(mar = c(1, 1, 2.5, 1), family = "sans")
    plot(NA, xlim = c(0.5, 10.5), ylim = c(6.9, 0.2), axes = FALSE, xlab = "", ylab = "", asp = 1)
    rect(2.5, 0.25, 8.5, 0.55, col = "#e9e2dc", border = NA)
    text(5.5, 0.4, "front of the class", cex = 0.8, col = "grey30")
    symbols(x, y, circles = rep(0.38, N), inches = FALSE, bg = col, fg = "white", add = TRUE)
    mtext("Who ended up where", side = 3, line = 1, font = 2, col = NAVY)
    legend("bottom", horiz = TRUE, bty = "n", pch = 21, pt.bg = c(RED, NAVY), col = "white", pt.cex = 1.8,
           legend = c(paste0("Tutoring (", sum(s$t), ")"), paste0("Control (", sum(!s$t), ")")), inset = -0.02, xpd = TRUE, cex = 0.9)
  })

  # Final grades in each group, with group means.
  output$grades <- renderPlot({
    s <- study()
    par(mar = c(3, 4.5, 2.5, 1), family = "sans")
    g <- factor(ifelse(s$t, "Tutoring", "Control"), levels = c("Tutoring", "Control"))
    stripchart(s$y ~ g, vertical = TRUE, method = "jitter", jitter = 0.18, pch = 19, cex = 1.1,
               col = adjustcolor(c(RED, NAVY), 0.6), ylim = c(40, 100), las = 1,
               ylab = "Final grade (%)", xlab = "", frame.plot = FALSE)
    m <- tapply(s$y, g, mean)
    for (i in 1:2) if (!is.na(m[i])) {
      segments(i - 0.3, m[i], i + 0.3, m[i], lwd = 4, col = c(RED, NAVY)[i])
      text(i + 0.32, m[i], f1(m[i]), pos = 4, cex = 0.9, font = 2, col = c(RED, NAVY)[i], xpd = TRUE)
    }
    mtext("Final grades", side = 3, line = 1, font = 2, col = NAVY)
  })

  output$estimate <- renderUI({
    s <- study()
    if (is.na(s$est)) return(p(class = "estimate", "Everyone ended up in the same group, so there's nothing to compare."))
    bias <- s$est - s$truth
    p(class = "estimate", HTML(paste0(
      "Your study says tutoring changed final grades by <strong>", signed(s$est), " points</strong>. ",
      "The true effect for this class is <strong>", signed(s$truth), " points</strong>, so your study was off by <strong>",
      signed(bias), "</strong>.")))
  })

  output$reveal <- renderUI({
    req(predicted())
    st <- STRATS[[input$strategy]]
    you <- c(good = "Good", problems = "Has problems", bad = "Bad")[[predicted()]]
    div(class = "reveal-box",
      span(class = "badge-v", style = paste0("background:", TIER_COL[[st$tier]]), st$verdict),
      span(class = "you", paste0("You predicted: ", you)),
      HTML(markdown(st$text)))
  })

  output$balance <- renderTable({
    s <- study(); balance(klass(), s$t)
  }, striped = TRUE, align = "lrrr", sanitize.text.function = function(x) x)

  observeEvent(input$run100, {
    res <- replicate(100, { d <- new_class(); s <- run_study(input$strategy, d)
                            c(err = s$est - s$truth, n = sum(s$t)) })
    many(list(id = input$strategy, err = res["err", ], n = res["n", ]))
  })
  output$many_plot <- renderPlot({
    m <- many(); req(m)
    err <- m$err[!is.na(m$err)]
    par(mar = c(4.5, 4.5, 1, 1), family = "sans")
    lim <- max(12, ceiling(max(abs(err))) + 1)
    top <- max(hist(err, breaks = seq(-lim, lim, by = 1), plot = FALSE)$counts) * 1.2
    hist(err, breaks = seq(-lim, lim, by = 1), xlim = c(-lim, lim), ylim = c(0, top), yaxs = "i", col = adjustcolor(NAVY, 0.8), border = "white",
         main = "", xlab = "How far each study's estimate was from the true effect (points)",
         ylab = "Number of studies", las = 1)
    abline(v = 0, col = RED, lwd = 3)
    text(0, par("usr")[4] * 0.95, "spot on", pos = 4, col = RED, font = 2, cex = 0.9)
  }, height = function() if (is.null(many())) 1 else 280)
  output$many_note <- renderUI({
    m <- many(); req(m)
    err <- m$err[!is.na(m$err)]
    p(class = "note", style = "font-size:15px;color:#221f2b", HTML(paste0(
      "On average, this strategy was off by <strong>", signed(mean(err)), " points</strong> ",
      "(", sum(abs(err) > 3), " of 100 studies were off by more than 3 points). ",
      "Tutoring group sizes ranged from ", min(m$n), " to ", max(m$n), " of ", N, " students.")))
  })

  # Running list of predictions vs verdicts.
  output$scores_block <- renderUI({
    if (length(reactiveValuesToList(predictions)) < 2) return(NULL)
    tagList(p(class = "sub", "Your predictions so far"), tableOutput("scores"))
  })
  output$scores <- renderTable({
    pr <- reactiveValuesToList(predictions)
    ids <- IDS[IDS %in% names(pr)]
    data.frame(Strategy = sapply(STRATS[ids], `[[`, "label"),
               "You predicted" = c(good = "Good", problems = "Has problems", bad = "Bad")[unlist(pr[ids])],
               Verdict = sapply(STRATS[ids], `[[`, "verdict"), check.names = FALSE)
  }, striped = TRUE)
}

shinyApp(ui, server)
