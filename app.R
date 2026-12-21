library(shiny)
source("model.R", local = TRUE)

panel <- function(id, title, caption) {
  tags$section(tags$h2(title), tags$canvas(id = id, role = "img",
    `aria-label` = title), tags$small(caption))
}

layer <- function(id, label, visible = FALSE) {
  tags$label(tags$input(type = "checkbox", id = id, checked = if (visible) "checked"),
             tags$span(class = id), label)
}

spectrum_controls <- tags$fieldset(id = "spectralControls", disabled = "disabled",
  tags$legend("Spectral density controls"),
  div(class = "spectralOptions",
    tags$label("Estimator", tags$select(`data-role` = "method",
      tags$option(value = "raw", "Raw periodogram"),
      tags$option(value = "daniell", selected = "selected", "Daniell window"),
      tags$option(value = "parzen", "Parzen window"),
      tags$option(value = "bartlett", "Bartlett window"))),
    tags$label("Scale", tags$select(`data-role` = "scale",
      tags$option(value = "db", "dB"), tags$option(value = "linear", "Linear"))),
    div(class = "smoothing",
      tags$label(tags$span(id = "parameter"), tags$output(id = "widthValue"),
        tags$input(type = "range", `aria-describedby` = "smoothingHelp")),
      tags$small(id = "smoothingHelp"))),
  div(class = "spectralLayers",
    tags$label(tags$input(type = "checkbox", checked = "checked", `data-role` = "theory"), " Theoretical density"),
    tags$label(tags$input(type = "checkbox", checked = "checked", `data-role` = "estimate"), " Estimated density"),
    tags$label(tags$input(type = "checkbox", checked = "checked", `data-role` = "system"), " System frequency"),
    tags$label(tags$input(type = "checkbox", `data-role` = "peak"), " Theoretical peak"))
)

reading_link <- function(url, label) {
  tags$li(tags$a(href = url, target = "_blank", rel = "noopener noreferrer", label))
}

spectrum_guide <- tags$details(class = "guide", id = "spectrumGuide",
  tags$summary("Understanding Spectral Density"),
  tags$h3("How do I read this graph?"),
  tags$p("Look for a peak. Its position tells you how fast the series tends to rise and fall. Slow cycles are on the left and fast cycles are on the right. For example, a peak near 0.17 means roughly one cycle every six observations."),
  tags$h3("Why does the blue line jump around?"),
  tags$p("The green line shows what the model predicts. The blue line uses just one run. Choose Raw periodogram, then New realization. Chance changes the blue spikes each time. Even a much longer run can still give a jagged line."),
  tags$h3("Why smooth the line?"),
  tags$p("Smoothing makes it easier to spot a broad pattern among the spikes. Too much smoothing can flatten a narrow peak or make two nearby peaks look like one."),
  tags$h3("Which way should I move the slider?"),
  tags$ul(
    tags$li(tags$strong("Daniell"), " averages the power at nearby frequencies. Move right to average more frequencies and get a smoother line."),
    tags$li(tags$strong("Parzen and Bartlett"), " compare pairs of observations separated by different time gaps. Both give less weight to distant pairs, but they do it at different rates. Move right to include longer gaps. This usually gives a less smooth line.")),
  tags$h3("Why are there two frequency markers?"),
  tags$p("Turn on both markers. The orange line shows the rhythm set by the root angle. The purple line marks the top of the green curve. Both roots shape that curve, so its peak can shift away from the orange line. As the roots move closer to the circle from outside, the peak usually gets sharper and moves closer to the orange line."),
  tags$h3("What changes when I choose dB?"),
  tags$p("On Linear, a tall peak can make smaller bumps hard to see. Switch to dB to bring them into view. The peaks stay at the same frequencies."),
  tags$details(class = "guide",
    tags$summary("Show the math behind the graph"),
    tags$p("Variance measures how much the series varies around its mean. On the linear scale, the area under the green curve tells us how much each range of frequencies contributes. The full curve has a matching half at negative frequencies. The area under both halves gives the total variance."),
    div(class = "varianceFormula", role = "math",
        `aria-label` = "Gamma at lag zero equals the integral from minus one half to one half of f of nu with respect to nu",
        tags$span("γ(0) = "),
        tags$span(class = "integral", "∫", tags$sup("0.5"), tags$sub("−0.5")), " f(ν) dν"),
    tags$p("Here γ(0) is the variance and f(ν) is the spectral density at frequency ν. The dB scale shows 10 log₁₀ f(ν). Use the linear scale when measuring area.")),
  tags$h3("Explore further"),
  tags$small("These resources open in a new tab."),
  tags$ul(
    reading_link("https://www.jezzamon.com/fourier/", "See how simple waves combine · Interactive guide by Jez Swanson"),
    reading_link("https://www.itl.nist.gov/div898/handbook/eda/section3/spectrum.htm", "Practice reading peaks in sample plots · NIST"),
    reading_link("https://online.stat.psu.edu/stat510/Lesson12", "Work through smoothing examples in R · Penn State"))
)

spectral_experiments <- tags$details(class = "guide", id = "experiments",
  tags$summary("Try these experiments"),
  tags$p("Choose a starting point. Each experiment keeps your seed. Changing the roots starts a new ensemble."),
  div(class = "presetChoices", role = "group", `aria-label` = "Spectral experiments",
    tags$button(`data-preset` = "noise", "1. New samples"),
    tags$button(`data-preset` = "smooth", "2. Smoothing"),
    tags$button(`data-preset` = "windows", "3. Parzen vs Bartlett"),
    tags$button(`data-preset` = "markers", "4. Two markers"),
    tags$button(`data-preset` = "scale", "5. Linear vs dB")),
  div(id = "exercise", hidden = "hidden",
    div(`aria-live` = "polite", tags$strong(id = "startingPoint"), tags$p(id = "instruction")),
    div(id = "steps"),
    tags$p(id = "question"))
)

ui <- fluidPage(
  tags$head(tags$link(rel = "stylesheet", href = "lab.css"),
            tags$script(src = "ensemble.js"), tags$script(src = "lab.js")),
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
        div(class = "toolbar", tags$span(id = "seed"), tags$button(id = "fresh", `data-add` = 1, disabled = "disabled", "New realization")),
        panel("trace", "Realization", "First 120 of 500 observations"),
        div(class = "pair",
          panel("acf", "Autocorrelation", "Lag in observations"),
          panel("spec", "Spectral Density", "Frequency in cycles per observation")
        ),
        div(class = "legend", tags$span("Sample"), tags$span("Theory"),
            tags$span("System frequency"), tags$span("Theoretical peak")),
        tags$table(id = "spectralSummary", hidden = "hidden",
          `aria-label` = "System and peak frequencies",
          tags$thead(tags$tr(tags$th("Source"), tags$th("Cycles per observation"),
                             tags$th("Period (observations)"))),
          tags$tbody(
            tags$tr(tags$th(scope = "row", "System"), tags$td(), tags$td()),
            tags$tr(tags$th(scope = "row", "Theoretical peak"), tags$td(), tags$td()),
            tags$tr(tags$th(scope = "row", id = "estimateLabel"), tags$td(), tags$td()))),
        div(id = "metrics"),
        spectrum_controls,
        spectrum_guide,
        spectral_experiments,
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
        div(class = "batch",
          lapply(c(1, 10, 50), function(n)
            tags$button(`data-add` = n, disabled = "disabled",
                        `aria-label` = paste("Add", n, if (n == 1) "realization" else "realizations"),
                        paste0("+", n))))),
      tags$p("Compare the paths at different times. Do they stay centered around zero with roughly the same spread?"),
      div(class = "toolbar",
        tags$span(id = "pathCount", role = "status"),
        tags$label("Vertical scale ",
          tags$select(id = "pathScale", disabled = "disabled",
            tags$option(value = "theoretical", "Theoretical (±4 SD)"),
            tags$option(value = "auto", "Auto"))),
        tags$span(id = "pathSD"),
        tags$button(id = "clearPaths", disabled = "disabled", "Keep latest only")),
      div(id = "capacity", role = "status"),
      div(class = "layers", role = "group", `aria-label` = "Ensemble plot layers",
        layer("individual", "Individual realizations", TRUE),
        layer("average", "Ensemble mean"),
        layer("band", "Ensemble mean ±1 SD"),
        layer("zero", "Theoretical mean"),
        layer("bounds", "Theoretical ±1 SD")),
      tags$small(id = "bandHint", role = "status"),
      div(id = "outside", role = "status"),
      div(class = "pathPlot",
        tags$canvas(id = "paths", role = "img", `aria-label` = "Overlaid realizations across 500 observations"),
        div(id = "cursorTrack", `aria-hidden` = "true", div(id = "cursor"))),
      tags$small("Observation 1–500 · The darker line is the latest realization. Changing the roots or resetting starts a new comparison."),
      tags$section(class = "guide",
        div(class = "toolbar",
          tags$h2("Distribution across realizations"),
          tags$label(class = "densityToggle",
            tags$input(type = "checkbox", checked = "checked"), " Theoretical Gaussian density")),
        tags$label(class = "timeChoice", "Observation ", tags$output(id = "timeValue"),
          tags$input(type = "range", min = 1, max = 500, step = 1, value = 250)),
        div(class = "distribution",
          div(tags$canvas(id = "histogram", role = "img", `aria-label` = "Density across realizations at the selected observation"),
              tags$small("Value of Xₜ · Fixed range ±4 theoretical SD"),
              div(id = "tails", role = "status")),
          div(tags$table(id = "moments",
                tags$thead(tags$tr(tags$th("Statistic"), tags$th("Empirical"), tags$th("Theoretical"))),
                tags$tbody(lapply(c("Mean", "Variance", "Standard deviation"), function(name)
                  tags$tr(tags$th(scope = "row", name), tags$td(), tags$td())))),
              tags$small(id = "sampleNote"))),
        tags$p("Drag the vertical line or use the slider to compare times. Each path contributes one value. The stationary Gaussian model has the same distribution at every time, but finite samples vary by chance.")),
      tags$details(class = "guide",
        tags$summary("How does an ensemble reveal the process?"),
        tags$p("One simulation gives one realization, a path of 500 observations. Together, independent paths from the same model form an ensemble. At each time, read vertically across paths to calculate the mean and sample standard deviation (SD). The shaded band extends one SD above and below that mean."),
        tags$p("With a few paths, chance fluctuations can pull the mean away from zero. As independent paths accumulate, the law of large numbers brings the mean toward zero and the sample variance toward the process variance at each time. Each new path still has the full variability of the process."),
        tags$p("Try hiding the paths and comparing the ensemble mean and band with the theoretical lines. Even constant mean and variance cannot establish weak stationarity on their own. The covariance between two times must also depend only on their lag.")
      )
    )
  )
)

server <- function(input, output, session) {
  current <- reactiveVal(NULL)
  valid_spectrum <- function(s) {
    is.list(s) && is.character(s$method) && length(s$method) == 1L &&
      is.numeric(s$width) && length(s$width) == 1L &&
      switch(s$method, raw = s$width == 0, daniell = s$width %in% seq(1, 51, 2),
             parzen = , bartlett = s$width %in% 5:200, FALSE)
  }
  observeEvent(input$model, {
    m <- input$model
    valid <- function(x, low, high) is.numeric(x) && length(x) == 1 &&
      is.finite(x) && x >= low && x <= high
    req(valid(m$r, .8, 1.8), valid(m$a, 15, 165), valid(m$s, 1, 1e8))
    req(valid(m$count, 1, 50), m$count %in% c(1, 10, 50), m$s >= m$count,
        valid(m$revision, 1, 1e9))
    req(valid_spectrum(m))
    data <- experiment(round(m$r, 2), round(m$a), as.integer(m$s), as.integer(m$count),
                       m$method, m$width)
    current(list(revision = m$revision, trace = data$trace))
    data$revision <- m$revision
    session$sendCustomMessage("result", data)
  })
  observeEvent(input$spectralEdit, {
    edit <- input$spectralEdit
    saved <- current()
    req(valid_spectrum(edit), !is.null(saved$trace), identical(saved$revision, edit$revision))
    estimate <- spectral_estimate(saved$trace, edit$method, edit$width)
    session$sendCustomMessage("spectralResult", list(revision = saved$revision,
      method = edit$method, width = edit$width, spectrum = estimate))
  })
}
shinyApp(ui, server)
