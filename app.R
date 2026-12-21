library(shiny)
source("model.R", local = TRUE)

panel <- function(id, title, caption) {
  tags$section(tags$h2(title), tags$canvas(id = id, role = "img",
    `aria-label` = title), tags$small(caption))
}

ui <- fluidPage(
  tags$head(tags$link(rel = "stylesheet", href = "lab.css"),
            tags$script(src = "lab.js")),
  tags$main(
    tags$header(tags$div(tags$small("TIME SERIES EXPLORER   /   AR(2)"),
                         tags$h1("Root Geometry Explorer")),
                tags$button(id = "reset", "Reset")),
    tags$p("Hold the angle at 60° and bring the roots closer to the circle. How long do the oscillations persist?"),
    div(class = "layout",
      tags$aside(
        panel("plane", "Lag polynomial roots", "Drag either root or use the sliders."),
        tags$label("Radius ", tags$output(id = "rval"),
          tags$input(id = "radius", type = "range", min = .8, max = 1.8, step = .01, value = 1.25)),
        tags$label("Angle ", tags$output(id = "aval"),
          tags$input(id = "angle", type = "range", min = 15, max = 165, step = 1, value = 60)),
        div(id = "status", role = "status"), div(id = "eq"),
        tags$button(id = "closer", "Try radius 1.05"),
        div(class = "guide",
          tags$p(tags$strong("The unit circle"), " marks distance 1 from the origin. Each green line runs from the origin to a root. Both lengths must exceed 1 for a stationary causal simulation."),
          tags$p(tags$strong("Why mirror images? "), "The lag polynomial has real coefficients, so a complex root a + bi always comes with its conjugate a − bi. They share a real part and have opposite imaginary parts. Their radii have equal lengths and opposite angles across the real axis.")
        )
      ),
      div(class = "right",
        div(class = "toolbar", tags$span(id = "seed"), tags$button(id = "fresh", "New realization")),
        panel("trace", "Realization", "First 120 of 500 observations"),
        div(class = "pair",
          panel("acf", "Autocorrelation", "Lag in observations"),
          panel("spec", "Spectrum · dB", "Cycles per observation · 7-bin smoothing")
        ),
        div(class = "legend", tags$span("Sample"), tags$span("Theory"), tags$span("Root frequency")),
        div(id = "metrics"),
        tags$section(class = "guide",
          tags$h2("Reading the root pair"),
          tags$table(id = "roots",
            tags$thead(tags$tr(tags$th("Root z"), tags$th("Absolute reciprocal |1/z|"),
                               tags$th("System frequency (cycles per observation)"))),
            tags$tbody()
          ),
          tags$p("The signed angles divided by 360° give opposite frequencies for one oscillation. The dashed line marks the positive frequency, which can differ from the spectral peak. Outside the circle, |1/z| gives the decay factor per lag.")
        )
      )
    ),
    tags$section(class = "overlay",
      div(class = "toolbar",
        tags$h2("Realizations of the same model"),
        tags$button(id = "addPath", "New realization")),
      tags$p("Compare the paths at different times. Do they stay centered around zero with roughly the same spread?"),
      div(class = "toolbar",
        tags$span(id = "pathCount", role = "status"),
        tags$button(id = "clearPaths", disabled = "disabled", "Keep latest only")),
      tags$canvas(id = "paths", role = "img", `aria-label` = "Overlaid realizations across 500 observations"),
      tags$small("Observation 1–500 · The darker line is the latest realization. Changing the roots or resetting starts a new comparison.")
    )
  )
)

server <- function(input, output, session) {
  observeEvent(input$model, {
    m <- input$model
    valid <- function(x, low, high) is.numeric(x) && length(x) == 1 &&
      is.finite(x) && x >= low && x <= high
    req(valid(m$r, .8, 1.8), valid(m$a, 15, 165), valid(m$s, 1, 1e8))
    session$sendCustomMessage("result", experiment(round(m$r, 2), round(m$a), as.integer(m$s)))
  })
}
shinyApp(ui, server)
