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
      tags$option(value = "daniell", "Daniell window"),
      tags$option(value = "parzen", selected = "selected", "Parzen window"),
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

ensemble_lesson <- function(id, question, action, answer) {
  div(id = paste0("lesson-", id), hidden = "hidden",
    tags$strong(question), tags$p(action),
    tags$details(tags$summary("Check your reasoning"), tags$p(answer)))
}

ensemble_experiments <- tags$details(class = "guide", id = "ensembleLessons",
  tags$summary("Try these ensemble experiments"),
  tags$p("Choose a question to set up the plots. Each experiment uses the paths you already have. Add paths with +10 or +50 above."),
  div(class = "presetChoices", role = "group", `aria-label` = "Ensemble experiments",
    tags$button(`data-lesson` = "spread", "1. More paths"),
    tags$button(`data-lesson` = "time", "2. Two averages"),
    tags$button(`data-lesson` = "growth", "3. Growing spread"),
    tags$button(`data-lesson` = "offset", "4. A lasting level")),
  div(id = "lessonCard", hidden = "hidden",
    ensemble_lesson("spread", "Do individual paths get less variable as you add more of them?",
      "Watch the orange mean and shaded band at observation 250. Add paths, then hide Individual realizations to see the band clearly. Compare its edges with the yellow dashes.",
      "The mean usually gets closer to zero as more paths contribute. The band measures how spread out the paths are. It approaches the yellow bounds because the spread of individual values stays the same. It is not a confidence interval for the mean."),
    ensemble_lesson("time", "Which average uses more data when you move the cursor?",
      "Try observations 1, 50 and 500. Follow the purple line in the lower plot. Then leave the cursor still and add paths. Pin a realization first if you want to keep following it.",
      "Moving right adds observations to one path’s running mean. Adding paths gives the orange mean more values at each time. For this AR(2) model, both averages tend toward zero, but either can move away from zero along the way."),
    ensemble_lesson("growth", "Can the mean stay at zero while the spread grows?",
      "Compare the yellow bounds at observations 1, 50 and 500. Check the variance plot below the histograms. Which process has a horizontal theoretical variance line?",
      "The AR(2) variance stays constant. The walk keeps every random step, so its variance grows by one per step. A zero population mean alone cannot make the walk stationary."),
    ensemble_lesson("offset", "Can a stationary path average to something other than zero?",
      "At observation 500, use Previous or Next to compare paths. Watch the purple running mean and the dotted level below. Which changes when you select a different path?",
      "A path keeps its starting level Z. Averaging quiets the noise, leaving that level behind. Different paths have different levels, which average toward zero across many paths. This stationary process fails the test for mean ergodicity."),
    div(class = "presetChoices", role = "group", `aria-label` = "Jump to observation",
        lapply(c(1, 50, 250, 500), function(t) tags$button(`data-time` = t, paste("t =", t)))),
    div(id = "lessonReading", role = "status"))
)

ensemble_guide <- tags$details(class = "guide",
  tags$summary("Understanding stationarity and ergodicity"),
  tags$p(tags$strong("Read across or down. "), "One simulated path is a realization. Together the paths form an ensemble. Read along one path to average its first t observations. Read down the cursor to average one value from each of M paths at the same time."),
  tags$p(tags$strong("Why does the orange line wiggle? "), "With a few paths, high and low values rarely balance exactly. At any fixed time, as you add independent paths, their mean approaches zero and their sample variance approaches the model variance. Each path still varies."),
  tags$p(tags$strong("What stays the same? "), "For weak stationarity, the population mean and variance must stay constant. How two observations vary together must also depend only on their distance apart. For example, observations 1 and 6 must have the same covariance as observations 101 and 106."),
  tags$p(tags$strong("Can one long path tell us the population mean? "), "When the time average approaches the population mean as the path grows, we call the process mean ergodic. The stationary AR(2) does this. Random level + noise is also stationary, but its time average keeps the path’s own level. A finite plot illustrates this difference. It cannot prove convergence."))

paired_histogram <- function(title, id) {
  div(tags$h3(title),
      tags$canvas(id = id, role = "img", `aria-label` = paste(title, "density at selected time")),
      tags$small(id = paste0(id, "Tails"), role = "status"))
}

paired_diagnostics <- tags$section(id = "pairedDiagnostics", class = "guide", hidden = "hidden",
  div(class = "toolbar",
    tags$h2("Distributions at observation ", tags$span(id = "pairedTime")),
    tags$label(tags$input(id = "pairedGaussian", type = "checkbox", checked = "checked"),
               " Theoretical Gaussian density")),
  div(class = "pairedHistograms",
      paired_histogram("Stationary AR(2)", "arHistogram"),
      paired_histogram("Random walk", "walkHistogram")),
  tags$small(id = "pairedHint"),
  tags$table(id = "pairedMoments", `aria-label` = "Statistics across paired paths at the selected time",
    tags$thead(
      tags$tr(tags$th(rowspan = 2, "Statistic"),
              tags$th(colspan = 2, scope = "colgroup", "AR(2)"),
              tags$th(colspan = 2, scope = "colgroup", "Random walk")),
      tags$tr(lapply(rep(c("Sample", "Theory"), 2), function(name) tags$th(scope = "col", name)))),
    tags$tbody(lapply(c("Mean", "Variance", "SD"), function(name)
      tags$tr(tags$th(scope = "row", name), tags$td(), tags$td(), tags$td(), tags$td())))),
  div(class = "toolbar",
    tags$h2("Variance across paths over time"),
    tags$label("Scale ", tags$select(id = "varianceScale",
      tags$option(value = "linear", "Linear"), tags$option(value = "log", "Logarithmic")))),
  div(class = "varianceLayers", role = "group", `aria-label` = "Variance curves",
      layer("arSample", "AR(2) sample", TRUE),
      layer("arTheory", "AR(2) theory", TRUE),
      layer("walkSample", "Walk sample", TRUE),
      layer("walkTheory", "Walk theory", TRUE)),
  div(id = "varianceNote", role = "status"),
  div(class = "pathPlot",
    tags$canvas(id = "variancePlot", role = "img", `aria-label` = "Ensemble variances by observation"),
    div(id = "varianceTrack", `aria-hidden` = "true", div(id = "varianceCursor"))),
  tags$small("Observation 1–500 · Drag the line to update both histograms and the table."),
  tags$p("The AR(2) model has the same variance at every time. Each new step adds one unit of variance to the walk. Try the logarithmic scale to see both curves when their sizes differ."))

mean_panel <- tags$section(id = "meanPanel", role = "tabpanel", hidden = "hidden",
  `aria-labelledby` = "meanTab",
  tags$h2("Time average and ensemble mean"),
  div(class = "meanKey",
    tags$span("Running mean of selected path"),
    tags$span("Ensemble mean at each time"),
    tags$span("Theoretical mean"),
    tags$span(id = "levelKey", hidden = "hidden")),
  div(class = "pathPlot",
    tags$canvas(id = "means", role = "img",
      `aria-label` = "Running mean and ensemble mean by observation, with theoretical mean zero"),
    div(id = "meanTrack", `aria-hidden` = "true", div(id = "meanCursor"))),
  tags$small("The purple line averages one path from its start. The orange line averages all paths at each observation. Drag either cursor to compare the two means."),
  div(class = "toolbar meanOptions",
    tags$h3(id = "meanHeading", "Selected realization"),
    tags$label("Time statistics ",
      tags$select(id = "timeMode",
        tags$option(value = "cumulative", "Cumulative"),
        tags$option(value = "full", "Full realization")))),
  tags$table(id = "comparison", `aria-label` = "Selected realization, ensemble and theoretical statistics",
    tags$thead(tags$tr(tags$th("Statistic"), tags$th(id = "timeColumn", "Selected path"),
      tags$th(id = "ensembleColumn", "Ensemble"), tags$th("Theory"))),
    tags$tbody(lapply(c("Mean", "Variance", "Standard deviation", "Count"), function(name)
      tags$tr(tags$th(scope = "row", name), tags$td(), tags$td(), tags$td())))),
  tags$small(id = "comparisonNote"),
  tags$p(id = "levelAverage", hidden = "hidden"),
  tags$p(id = "walkAverage", hidden = "hidden"),
  tags$p(id = "arAverage", "For this stationary AR(2) model, a longer path and more independent paths give two ways to estimate the same mean. Neither estimate has to improve at every step. A finite plot alone cannot prove ergodicity."))

# Static files can outlive a Shiny server restart in an open browser profile.
# Change the URL with the file contents so linked scripts stay compatible.
asset_url <- function(name) {
  paste0(name, "?v=", unname(tools::md5sum(file.path("www", name))))
}

ui <- fluidPage(
  tags$head(tags$link(rel = "stylesheet", href = asset_url("lab.css")),
            tags$script(src = asset_url("ensemble.js")),
            tags$script(src = asset_url("ergodicity.js")),
            tags$script(src = asset_url("model-requests.js")),
            tags$script(src = asset_url("lab.js"))),
  tags$main(
    tags$header(tags$div(tags$small("TIME SERIES EXPLORER"),
                         div(class = "explorerTitle",
                             tags$h1("Stochastic Process Explorer"),
                             tags$span(id = "upperModel", role = "status"))),
                tags$button(id = "reset", "Reset")),
    tags$p("Hold the angle at 60° and bring the roots closer to the circle. How long do the oscillations persist?"),
    div(class = "layout",
      tags$aside(
        panel("plane", "Root Geometry", "Drag either lag-polynomial root or use the sliders."),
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
      ensemble_experiments,
      div(id = "ensembleTabs", role = "tablist", `aria-label` = "Explore realizations",
        tags$button(id = "distributionTab", role = "tab", `aria-selected` = "true",
          `aria-controls` = "distributionPanel", "Ensemble"),
        tags$button(id = "meanTab", role = "tab", `aria-selected` = "false",
          `aria-controls` = "meanPanel", tabindex = "-1", "Ergodicity"),
        tags$button(id = "compareTab", role = "tab", `aria-selected` = "false",
          `aria-controls` = "comparePanel", tabindex = "-1", "Process comparison")),
      div(id = "comparePanel", role = "tabpanel", hidden = "hidden", `aria-labelledby` = "compareTab",
        tags$label("Vertical limits ",
          tags$select(id = "compareScale", tags$option(value = "independent", "Independent"),
            tags$option(value = "shared", "Shared"))),
        tags$p("Both paths use the same random steps. Use independent limits to see the shape of each group, then shared limits to compare their spread. Turn on Theoretical ±1 SD to see how the spread changes over time.")),
      div(class = "processChoice",
        tags$label("Process ",
          tags$select(tags$option(value = "ar", "Stationary AR(2)"),
                      tags$option(value = "walk", "Random walk"),
                      tags$option(value = "level", "Random level + noise"))),
        tags$span(id = "processHint", role = "status")),
      tags$small("All three models share the same shocks for each seed. Switching views keeps the upper AR(2) plots unchanged. Editing the roots restarts the ensemble."),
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
      div(id = "noLayers", hidden = "hidden",
        tags$span(role = "status", "All available plot layers are hidden. "),
        tags$button(id = "restorePaths", "Show realizations")),
      tags$small(id = "bandHint", role = "status"),
      div(id = "outside", role = "status"),
      tags$fieldset(id = "picker", disabled = "disabled", `aria-label` = "Select a realization",
        tags$label("Realization ", tags$input(id = "pathNumber", type = "number", min = 1, step = 1),
                   " ", tags$span(id = "pathTotal")),
        tags$button(id = "previousPath", "Previous"),
        tags$button(id = "nextPath", "Next"),
        tags$button(id = "randomPath", "Random"),
        tags$button(id = "followPath", "Follow latest"),
        tags$label(tags$input(id = "soloPath", type = "checkbox"), " Selected only"),
        tags$span(id = "selectedSeed", role = "status")),
      tags$h3(id = "arTitle", hidden = "hidden", "Stationary AR(2) ", tags$small(id = "arReadout")),
      div(class = "pathPlot",
        tags$canvas(id = "paths", role = "img", `aria-label` = "Overlaid realizations across 500 observations"),
        div(id = "cursorTrack", `aria-hidden` = "true",
            tags$canvas(id = "highlight"), div(id = "cursor"),
            div(id = "pathPreview", hidden = "hidden"))),
      div(id = "walkPlot", hidden = "hidden",
        tags$h3("Random walk ", tags$small(id = "walkReadout")),
        div(class = "pathPlot",
          tags$canvas(id = "walkPaths", role = "img", `aria-label` = "Paired random walks"),
          div(id = "walkTrack", `aria-hidden` = "true",
            tags$canvas(id = "walkHighlight"), div(id = "walkCursor"),
            div(id = "walkPreview", hidden = "hidden")))),
      tags$small("Hover to preview a path. Click to pin it in dark blue or choose its number above. Drag the vertical line to change the observation. The upper plots always use the latest AR(2) realization."),
        tags$label(class = "timeChoice", "Observation ", tags$output(id = "timeValue"),
          tags$input(type = "range", min = 1, max = 500, step = 1, value = 250)),
      paired_diagnostics,
      mean_panel,
      tags$section(id = "distributionPanel", role = "tabpanel", `aria-labelledby` = "distributionTab",
        div(class = "toolbar",
          tags$h2("Distribution across realizations"),
          tags$label(class = "densityToggle",
            tags$input(type = "checkbox", checked = "checked"), " Theoretical Gaussian density")),
        div(class = "distribution",
          div(tags$canvas(id = "histogram", role = "img", `aria-label` = "Density across realizations at the selected observation"),
              tags$small(id = "histRange"),
              div(id = "tails", role = "status")),
          div(tags$table(id = "moments",
                tags$thead(tags$tr(tags$th("Statistic"), tags$th("Empirical"), tags$th("Theoretical"))),
                tags$tbody(lapply(c("Mean", "Variance", "Standard deviation"), function(name)
                  tags$tr(tags$th(scope = "row", name), tags$td(), tags$td())))),
              tags$small(id = "sampleNote"))),
        tags$p(id = "distributionHint")),
      ensemble_guide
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
