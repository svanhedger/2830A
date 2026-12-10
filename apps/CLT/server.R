# Server logic for the CLT "Mystery Distribution" demo.

library(shiny)

# The population: 100,000 values from a uniform distribution (0 to 60).
# Same seed as mystery-dist.R, so it matches the histogram shown in the reveal.
set.seed(1234567)
uniform_dist <- runif(n = 100000, min = 0, max = 60)

function(input, output, session) {
  clickCounter <- reactiveVal(1)
  my_vector <- reactiveVal(numeric())
  observeEvent(input$myButton, {
    current_count <- clickCounter()
    clickCounter(current_count + 1)

    cursample <- sample(uniform_dist, 30)
    cursample_mean <- mean(cursample)

    my_vector(c(my_vector(), cursample_mean))

    output$randomSample <- renderText({
      paste("Your sample mean is: ", round(cursample_mean, digits = 2))
    })
    output$clickCounter <- renderText({
      paste("You have generated ", current_count, "sample(s)")
    })
    output$current_mean_sample_dist <- renderText({
      paste("Current mean of the sampling distribution: ", round(mean(my_vector()), digits = 2))
    })
    output$current_se_sample_dist <- renderText({
      paste("Current standard error of the sampling distribution: ", round(sd(my_vector()), digits = 2))
    })
    output$sample_dist_hist <- renderPlot({
      hist(my_vector(), main = "Sampling Distribution of Mystery Distribution",
           col = "dodgerblue3", border = "black", xlab = "Value", ylab = "Count")
    })
  })
}
