# Time Series Explorer | High-level design and module map

Design draft • updated December 25, 2026 • Proposed repository path `docs/architecture/high-level-design.md`

The MVP uses R Shiny. This draft proposes one application, one experiment per browser session, and two entry points into the same workspace. The first opens a model whose properties the learner controls. The second opens observations from a curated dataset and lets the learner infer a model. Both support the same practical question: how much can I learn about a process from one observed series?

The runtime and host decisions are recorded in [infrastructure.md](infrastructure.md). The module names and delivery slices below are proposals for the next MVP scoping discussion.

## The learner’s workspace

**Explore a model.** Open a damped AR(2) example. The screen shows the equation, a conjugate pair of roots outside the unit circle, a simulated realization, and aligned views of the autocorrelation and spectrum. Hold the random seed and root angle fixed while moving the roots toward the circle from outside. The learner can see the oscillation decay more slowly. Change the seed to see a different realization of the same process. The theoretical curves stay fixed when only the seed changes.

**Explore data.** Open a regularly sampled series with its sampling interval, units and source visible. Inspect its time plot and sample ACF, choose a candidate model, fit on a training prefix, then examine residuals and compare forecasts with a held-out suffix. Switching tabs preserves the experiment. A lesson link may supply a starting dataset or model and a question. Its controls and computations come from the same modules available in free exploration.

## Stochastic Process Explorer

Time Series Explorer is the project name. Root Geometry is the editing panel. The upper model badge counts coefficients from each accepted result, including zero intermediate lags. It stays visible when simulation pauses. Other processes in the lower workspace do not change this label.

### Shared root factors

The page sends an ordered list of factors with unique text IDs. A real factor carries a signed root. A conjugate pair carries a radius and an angle in degrees. [R/root_factors.R](../../R/root_factors.R) constructs the lag polynomial directly and retains the supplied order, roots with multiplicity, positions, derived coefficients, model order, stationarity and innovation variance. For reproducible arithmetic, R multiplies a separate copy of the polynomial terms in order of degree, root magnitude and angle. Positive and negative real roots use 0° and 180° respectively. IDs and display order stay attached to the original factors and roots. Each calculation and each simulated path uses this same model. Coefficient-only calls still recover roots.

[R/model_requests.R](../../R/model_requests.R) validates the request independently of any client-derived fields. The page uses 500 observations, 1, 10 or 50 paths per request, positive integer seeds up to 100 million, root magnitudes from 0.8 to 1.8 and pair angles from 15° to 165°. The request layer permits orders up to four for fixtures. The visible editor sends only pair A. The single-pair lesson keeps 1,500 history steps. Other configurations use the automatic history below, with fixed retained shocks and level.

The browser compares sorted copies of the mathematical terms including duplicates, signed roots, full-precision pair parameters and innovation variance. It preserves IDs and display order separately. Length must match independently. Reordering cannot supersede a pending batch. An explicit addition advances the seed only on success. Reset always replaces the ensemble.

Validation and numerical failures carry the request revision, category and a message. A numerical failure retains the classification. The browser hides stale results while leaving the geometry editable. Retry repeats the failed action with a fresh revision. The server clears the saved trace on a pause or failure. Spectral edits require a matching revision and carry their own edit ID to reject obsolete replies. Missing theoretical peaks have no marker and show unavailable frequency and period.

### Root rendering

[model.R](../../model.R) returns frequency, period and reciprocal references keyed by factor ID, including when simulation pauses. [www/roots.js](../../www/roots.js) normalizes scalar coefficients and positions to arrays, draws the ordered factors and formats root rows and the recurrence. Coincident roots keep separate table rows. The spectrum draws one line per distinct nonnegative system frequency. An absent reference is unavailable, while a frequency of zero has no finite period.

Drawing and hit testing use the same scale on both axes. The editor previews the conjugate pair locally, commits once on pointer release and discards a canceled drag. [www/lab.js](../../www/lab.js) owns the committed model and sends edits through the existing request controller. When an edit interrupts a drag, the editor clears preview ownership before releasing pointer capture and redraws the committed factors. A slider saves its new value first and then reapplies only that value. Presets, Reset and accepted factor replacements also cancel active previews. Late pointer events cannot commit a canceled edit. Only the conjugate pair is editable in 3B.1. Real-root rendering is exercised through fixtures.

### Finite AR engine

[R/ar_model.R](../../R/ar_model.R) works with arbitrary finite orders. The visible editor still uses one conjugate pair. For lag roots zⱼ, multiply (1 − B/zⱼ) and negate all coefficients after the constant term. The displayed roots are zeros of the lag polynomial. Their reciprocals set the decay and oscillation of the recursion. Real filters require conjugate pairs. Construction pairs complex roots to relative tolerance 10⁻¹², then uses real quadratic factors.

Classify supplied roots directly. Moduli within 10⁻⁸ of one are on the boundary. Every modulus must exceed 1 + 10⁻⁸ for causal simulation. Coefficient-only calls recover roots with `polyroot`. Recovery removes tiny imaginary parts on real roots and averages conjugate discrepancies up to relative 10⁻⁶. If roots remain unmatched or fail to reconstruct the polynomial, recovery uses reciprocal eigenvalues of the real companion matrix. Both routes check the maximum coefficient error against 10⁻¹⁰ times the largest absolute polynomial coefficient, including the constant 1. Repeated roots can still split numerically, so recovered positions near the boundary are less reliable. The variance solve uses Yule–Walker equations through lag p and rejects reciprocal condition numbers below 10⁻¹². The ACF uses `stats::ARMAacf`.

The AR(2) lesson always filters 1,500 history values before retaining 500 observations. At fixed seed and length, [R/simulation.R](../../R/simulation.R) draws that original history, retained unit shocks and Z in that order. Shorter histories use the most recent suffix. Longer ones prepend additional draws in reverse order. Only the AR filter receives innovation scaling. Standalone automatic burn-in uses at least 1,500 steps and rounds (18 + 4(p − 1)) / log(min |zⱼ|) up to allow more decay time for slow or repeated modes. This heuristic rejects automatic histories above two million steps. Compare with a longer explicit history when convergence is uncertain.

The peak search locates minima of the squared lag-polynomial magnitude on the nonnegative half of the frequency axis. It uses cosine differences to measure changes without the constant term, so weak spectral slopes remain visible. Steps within 64 machine epsilons of the summed absolute lag weights in the difference formula are treated as unresolved. The first and last resolved slopes classify the endpoints. Each rise followed by a fall in power brackets one maximum for bounded optimization on a grid spaced 1/32768 cycle per observation. Maxima within 10⁻⁸ cycle are merged. Features narrower than a grid interval can be missed. A flat spectrum has no isolated maxima. Zero frequency has no finite period.

### First-release layout

Keep all four views visible together on desktop. Give the left third to the root plot and controls. Use the full width of the right column for the realization, with the ACF and spectrum side by side below it. On a narrow screen, stack the root controls, realization, ACF and spectrum in that order.

| View | What the learner sees and controls |
|---|---|
| Root geometry | Equal real and imaginary scales, a unit circle, conjugate handles and rays from the origin. Drag either root or use keyboard-accessible radius, angle and coefficient inputs. Show the current recurrence and stationarity status. |
| Realization | Start with 500 observations. Show the first 120 for readable cycles and label the visible range. Display the seed and offer New realization and Reset. Use all 500 observations for the sample diagnostics. |
| Realization overlay | Below the four views, compare all 500 observations across seeds on a common vertical scale. Theoretical fixes the limits at ±4 unconditional standard deviations. Auto rounds the largest absolute observation up to a whole number and uses symmetric limits. |
| ACF | Draw sample bars and a theoretical line at matching integer lags. Keep the vertical scale at −1 to 1. |
| Spectrum | Overlay a smoothed sample periodogram and theoretical density on the same scale. Label the smoothing and units. Mark the root frequency with a dashed line and identify the theoretical peak separately. |

Use a shared legend with consistent colors and distinct marks for sample and theory. During a drag, preview the conjugate pair locally. On release, update the equation and all dependent plots together. Clear invalid plots when the roots reach or cross the boundary.

### Ensemble selection and planned process comparison

[Decision 004](../decisions/004-ergodicity.md) records the process definitions and the staged design. The browser keeps the selection by seed. A separate transparent canvas renders the selected and preview paths without repainting the ensemble on each pointer move. Hit testing checks nearby segments in plot coordinates. The vertical line has its own drag target and keyboard slider. The histogram and all empirical overlays continue to include every retained path.

The Ensemble and Ergodicity tabs share the selection, retained data and observation time. A separate aligned graph shows the running mean, the ensemble mean at each time and the model mean. The comparison table uses the selected prefix by default. Full realization fixes only the path column at 500 observations. Sample variances use divisor n − 1 along the path and M − 1 across paths, with variance and SD unavailable for a single value. The theory column describes the process marginal distribution. Moving either cursor updates the visible statistics locally.

The Process comparison tab uses the same paired seeds, selection, layer controls and cursor for vertically stacked AR(2) and random walk ensembles. Both plots have equal dimensions. Independent limits use each process’s own range. Shared limits take the larger symmetric range after applying Theoretical or Auto scaling to each. Hit testing uses the dimensions and limits of the plot under the pointer. Switching back restores the prior single-process choice without new simulations. Keep cumulative sample calculations in `www/ergodicity.js`. Each seed produces one AR(2) path and one zero-drift random walk in `R/simulation.R`. The walk starts at zero after the AR burn-in and accumulates the retained innovations. `R/ensemble.R` supplies its marginal variance t, SD √t, reference Gaussian and running mean variance (t+1)(2t+1)/(6t). The browser holds all three paths by seed. The process selector changes the lower view locally. Additions and removals apply to all three paths. All views pause when AR(2) simulation is unavailable. Keep Shiny coordination in `app.R` and the existing spectral estimators in `R/spectral.R`. Regression tests check the original seeded filter output.

Ensemble and Ergodicity also offer a stationary random-level model. After drawing the original shocks, R draws one independent standard normal Z per seed. It returns Z and the 500 values Z + εₜ using the retained shocks. The marginal variance is 2 and the running mean variance is 1 + 1/t. The selected seed determines the dotted level reference in Ergodicity. Process comparison continues to show AR(2) and the walk. Returning restores the chosen process without a request.

The four guided ensemble experiments configure the lower view in the browser. Selecting one sets the relevant tab, plot layers, scale and observation without a simulation request. Readings reuse sample moments from the current ensemble and selected path, plus theory supplied by R. Changing tabs or processes manually clears the prompt. Reset closes the lesson and restores the opening settings.

### Three experiments in the opening lesson

| Question | Controlled change | Expected observation |
|---|---|---|
| How long does an oscillation persist? | Start at 60° and reduce the radius from 1.25 to 1.05 with the same innovations. | The decay factor increases from 0.800 to about 0.952 per lag. The ACF envelope decays more slowly and the spectrum narrows around its peak. |
| What sets the cycle length? | Keep the radius at 1.05 and rotate from 60° to 30° with the same innovations. | The root period doubles from 6 to 12 observations. The frequency marker moves from 1/6 to 1/12 cycle per observation. |
| What changes by chance? | Keep the model and sample size fixed and choose New realization. | The sample plots change. The theoretical ACF and spectrum remain identical. |

### Proposed enhancements after the first release

- Let learners lock radius or angle while dragging. Allow them to pin a reference model, overlay its roots and theoretical curves in gray, and lock plot scales for direct comparisons.
- Link root hover or keyboard focus to the corresponding frequency marker. Show a factor table with modulus, angle, frequency, period and damping factor.
- Add an equation inspector that shows the recurrence, lag polynomial and conjugate factorization for the same coefficients.
- Offer an advanced 3D view of the surface 1/|Φ(z)|² over the complex plane. Highlight its trace along the unit circle and align that trace with the 2D theoretical spectrum, accounting for innovation variance and frequency normalization. Cap displayed heights near singularities and label the cap.

## Module map

A module below is an ownership boundary within the same R application. Several modules can appear together on a single screen.

| Module | Learner action or responsibility | Inputs → outputs | Proposed delivery |
|---|---|---|---|
| Workspace and experiment controller | Open a preset, navigate, reset, change the seed or export the experiment | User actions and validated settings → session state and current experiment revision | First slice, then export/import |
| Model and Root Geometry Explorer | Drag a root or enter coefficients. See the equation, modulus, angle and stationarity status | An edited root pair or coefficients → one validated model specification | First slice, AR(2) conjugate pair |
| Series source | Simulate from a model or select a bundled dataset. Show the time index, units and provenance | Model + seed + length, or dataset ID + version → indexed observations | Simulation first, curated series second |
| Diagnostics | Compare the realization and sample ACF/spectrum against theoretical curves when available | Observations → empirical diagnostics. Model specification → theoretical diagnostics | First slice, then residual diagnostics |
| Fit and forecast | Choose a training cutoff, fit a candidate, inspect residuals and forecast the withheld values | Training observations + candidate + horizon → fitted model, residuals, forecasts, intervals and holdout errors | Second workflow |
| Lesson and case-study catalog | Open an experiment with a question and suggested manipulations | Versioned lesson definition → preset, prompts and dataset/model references | One root lesson first, then one observed-data lesson |
| Statistical core | Implement model conventions, simulation, diagnostic calculations, fitting and forecasting as ordinary R functions | Explicit values → numerical results, validation status and warnings | Built alongside each slice and tested independently of Shiny |

The experiment controller owns mutable state. Each Shiny module receives the inputs it needs and sends edit requests back to the controller. Views consume computed results. This lets a coefficient edit and a root drag use the same validation and update path, and lets a lesson reuse a calculation without copying it.

## Dependency and update map

```mermaid
flowchart TD
    A["Preset or learner edit"] --> B["Session controller"]
    B --> C["Model specification"]
    B --> D["Curated series"]
    C --> E["Seeded simulation"]
    C --> F["Roots and theoretical diagnostics"]
    E --> G["Active observations"]
    D --> G
    G --> H["Sample diagnostics"]
    G --> I["Training split and fit"]
    I --> J["Residuals and forecasts"]
```

The arrows indicate dependencies. A model edit regenerates observations only in simulation mode. When exploring curated data, changing a candidate model leaves the observations fixed. Sample diagnostics use the active observations or a clearly labeled training subset. Theoretical curves always identify their source as the generating model or a fitted candidate.

## Contracts that affect statistical interpretation

- **Root convention.** Display roots of the lag polynomial. For AR(2), use Φ(z) = 1 − φ₁z − φ₂z². With conjugate roots of modulus r and angles ±θ, set φ₁ = 2 cos(θ)/r and φ₂ = −1/r². The causal stationary region is r > 1. Preserve conjugacy when dragging. Label θ/(2π) in cycles per observation as the root frequency. A spectral peak can occur at a different frequency.
- **Spectral estimation.** [R/spectral.R](../../R/spectral.R) accepts finite, regularly sampled real series. Each estimator returns a data frame with `frequency` in cycles per observation and `density` in linear two-sided units. The displayed half has no doubling. Raw and Daniell omit DC and use bins 1 through floor(N/2). Daniell averages available bins at each edge. Parzen and Bartlett include zero on the same Fourier grid and taper the demeaned autocovariances with divisor N. Their bandwidth is the lag at which the weight reaches zero. Only the display conversion floors zero power. Material negative values raise an error.
- **AR(2) spectrum.** [model.R](../../model.R) uses the engine’s theoretical density and applies the Parzen default with maximum lag 50 to the latest realization. The server stores the latest path and model revision in a session-local reactive value. Spectral edits send only method, bandwidth and revision. The browser rejects responses for obsolete settings and uses the returned estimate frequencies. R supplies linear and dB values together, so display switches and layer toggles redraw locally. The single peak marker uses the strongest maximum returned by the engine. The original quadratic formula remains a test reference.
- **Spectral comparison.** The vertical label follows the selected scale. The legend uses a thinner blue estimate, a thicker green theory curve, an orange dashed system marker and a purple dotted theoretical peak. The table reports cycles per observation and periods in observations. The refined theoretical peak uses continuous frequency, while the estimate uses the largest linear-power ordinate on the estimator’s own grid, taking the lowest frequency in a tie. Zero frequency has no finite period. The table follows the last completed estimate and hides while stationary views pause.
- **Spectral controls.** Daniell spans run from 1 to 51 in odd steps. Parzen and Bartlett each retain a distinct maximum lag from 5 to 200, initially 50. Raw hides the slider. Slider edits wait 75 ms after the last input before requesting an estimate. Reset restores Parzen with maximum lag 50, dB, both curves and the system frequency. Disable controls while waiting for a model response or when stationary views pause.
- **Spectral guide.** The guide starts with reading peaks and comparing the curves. A separate disclosure contains the variance integral. Optional external readings open in a new tab. Opening it changes only the local page layout.
- **Guided spectral experiments.** Presets set the starting radius, angle and spectrum controls while preserving the seed. The five comparisons use raw samples, Daniell spans 1–51, Parzen and Bartlett at lag 50, both markers at 30°, and linear versus dB at radius 1.02. The last two use seven-bin Daniell smoothing. Step buttons use the same model, estimator or display update as the corresponding manual controls.
- **Batch generation.** The upper New realization button and +1 advance one seed. +10 and +50 request consecutive seeds ending at the requested latest seed. Each Shiny response carries earlier paths in seed order and the latest path with diagnostics. R uses 1,500 burn-in observations and 500 retained observations per seed, computing theory once per request. [The request controller](../../www/model-requests.js) ignores redundant geometry events, accepts only the pending revision and appends a completed batch once. A genuine edit cancels an outstanding batch and starts a new ensemble from the last accepted seed. Reset always supersedes pending work and restores seed 35. Generation is disabled while pending or paused. Browser memory holds up to 500 paths per session (defined by `maxPaths` in `www/lab.js`). Disable batches that would exceed capacity. Keep latest only preserves the latest path and seed.
- **Ensemble statistics.** At each observation time, the browser computes the mean and sample SD across the retained paths using Welford’s update with divisor M − 1. With one path, the mean equals the path and the sample SD is unavailable. The optional shaded band spans the ensemble mean ± one sample SD. Compare it with fixed reference lines at zero and ± the model SD from R. Auto expands to include the selected band. Layer changes redraw locally and preserve the ensemble. Reset shows only the individual paths.
- **Distribution across realizations.** Drag the vertical cursor or use the observation slider (1–500, initially 250). The browser caches 20 equal-width bins spanning ±4 SDs for AR(2). For the walk, 80 bins span ±4√500 across all times. Both the walk histogram and the fixed ensemble scale use these final-time limits. Bar heights divide counts by the full path count and bin width. Report out-of-range values separately and include them in all moments. The density axis covers the highest bar across all times and the Gaussian peak from R. Both axes stay fixed while selecting times. Show rug marks for up to 30 paths and omit empirical variance and SD for a single path. Changing time or toggling the Gaussian redraws the distribution locally.
- **Process comparison diagnostics.** Both histograms and the moments table follow the shared observation slider and the cursor on either path plot or the variance plot. Histogram scales remain independent even when path limits are shared. The browser caches each process’s sample variance across M paths at each time using the sum of squared deviations divided by M − 1. With one pair, only theoretical variance curves are available. The four curves can be toggled separately. Logarithmic mode skips zero values with a notice. Cursor movement updates the distributions, table and cursor positions locally without redrawing the variance curves or requesting simulations.
- **Ensemble scale.** For stationary roots and unit innovation variance, R returns γ(0) = (1 − φ₂) / ((1 + φ₂)((1 − φ₂)² − φ₁²)) and σₓ = √γ(0). The browser displays σₓ and defaults to ±4σₓ on load and Reset. Changing scale redraws the overlay using the same observations. Clip only the drawing and count observations beyond the limits. Root edits start a new comparison. At or inside the unit circle, omit both moments, clear the warning and disable the selector.
- **Boundary behavior.** Keep the polynomial and root geometry visible on or inside the unit circle. Mark the model status, suppress stationary theoretical curves and disable the stationary simulator. Use a documented numerical tolerance at the boundary. Offer numeric controls alongside dragging so a learner can reproduce an exact example.
- **Repeatable comparisons.** Store the simulation seed, sample size and innovation settings with the model. Reuse the innovation sequence for a coefficient-only change at fixed simulation settings, including a common initialization/burn-in policy. Label finite-sample estimates separately from theoretical quantities and state the spectral units and normalization.
- **Fit and forecast.** Keep the generating model and fitted candidate in separate fields. Record estimator, model order, intercept/mean convention, training cutoff and forecast horizon. Fit only on the training prefix. Plot forecasts and intervals from that cutoff, report holdout error beside a last-observation benchmark, and surface convergence failures before showing results.
- **Session lifetime.** Store inputs and current results in the active Shiny session. An export contains schema version, app version, dataset ID/version or simulation recipe, model settings and split. Import validates these fields and recomputes derived results. A public preset contains only redistributable data or references to versioned assets. This supports reconstruction on a replacement Droplet.
- **Responsiveness.** Preview the root position during a drag and commit one validated update on release. Run model fits on an explicit action. Tag fit results with the input revision so a completed fit cannot overwrite a later experiment. Measure response time before moving fits to a bounded background worker pool.

## Build sequence and acceptance examples

| Slice | Demonstration that completes it |
|---|---|
| 1. Root-to-realization lesson | Open AR(2) with r = 1.25 and θ = π/3. The equation shows φ₁ = 0.8 and φ₂ = −0.64. Moving r toward 1 increases persistence at fixed angle. Changing the seed updates the sample plots while the equation and theoretical plots stay fixed. Reaching r = 1 triggers the boundary behavior. |
| 2. Observed-data workflow | Load one versioned series and withhold its last h observations. Fitting the same candidate twice with the same training prefix gives the same forecast. Changing only the withheld observations changes the reported error while leaving that forecast intact. |
| 3. Shareable public MVP | Export either experiment, start a new session and import it. The same release recreates the settings and numerical results within documented tolerances. Two simultaneous browsers keep independent settings. Exercise the infrastructure plan’s 20-session load test while a fit is running. |

Keep `app.R` small. Put session and UI modules under `R/` alongside a clearly separated collection of pure statistical functions. Place browser interaction code under `www/`, versioned presets and lesson text under `inst/lessons/`, and numerical fixtures and browser checks under `tests/`. The first slice should be runnable locally before committing to a larger feature catalog.

**Later extensions.** A Linux CPU-utilization case can reuse the curated-series loader, sampling metadata and diagnostic views. An acoustic impulse-response case can reuse the time and frequency axes, with a dedicated view for magnitude response and decay. Those cases introduce different scientific interpretations. Give them their own lessons and explicit units. Seasonal models, differencing workflows, VAR and automated model searches can be scoped after the two initial learner workflows are working.
