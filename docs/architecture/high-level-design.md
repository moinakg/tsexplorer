# Time Series Explorer | High-level design and module map

Design draft • updated December 20, 2026 • Proposed repository path `docs/architecture/high-level-design.md`

The MVP uses R Shiny. This draft proposes one application, one experiment per browser session, and two entry points into the same workspace. The first opens a model whose properties the learner controls. The second opens observations from a curated dataset and lets the learner infer a model. Both support the same practical question: how much can I learn about a process from one observed series?

The runtime and host decisions are recorded in [infrastructure.md](infrastructure.md). The module names and delivery slices below are proposals for the next MVP scoping discussion.

## The learner’s workspace

**Explore a model.** Open a damped AR(2) example. The screen shows the equation, a conjugate pair of roots outside the unit circle, a simulated realization, and aligned views of the autocorrelation and spectrum. Hold the random seed and root angle fixed while moving the roots toward the circle from outside. The learner can see the oscillation decay more slowly. Change the seed to see a different realization of the same process. The theoretical curves stay fixed when only the seed changes.

**Explore data.** Open a regularly sampled series with its sampling interval, units and source visible. Inspect its time plot and sample ACF, choose a candidate model, fit on a training prefix, then examine residuals and compare forecasts with a held-out suffix. Switching tabs preserves the experiment. A lesson link may supply a starting dataset or model and a question. Its controls and computations come from the same modules available in free exploration.

## Root Geometry Explorer

### First-release layout

Keep all four views visible together on desktop. Give the left third to the root plot and controls. Use the full width of the right column for the realization, with the ACF and spectrum side by side below it. On a narrow screen, stack the root controls, realization, ACF and spectrum in that order.

| View | What the learner sees and controls |
|---|---|
| Root geometry | Equal real and imaginary scales, a unit circle, conjugate handles and rays from the origin. Drag either root or use keyboard-accessible radius, angle and coefficient inputs. Show the current recurrence and stationarity status. |
| Realization | Start with 500 observations. Show the first 120 for readable cycles and label the visible range. Display the seed and offer New realization and Reset. Use all 500 observations for the sample diagnostics. |
| ACF | Draw sample bars and a theoretical line at matching integer lags. Keep the vertical scale at −1 to 1. |
| Spectrum | Overlay a smoothed sample periodogram and theoretical density on the same scale. Label the smoothing and units. Mark the root frequency with a dashed line and identify the theoretical peak separately. |

Use a shared legend with consistent colors and distinct marks for sample and theory. During a drag, preview the conjugate pair locally. On release, update the equation and all dependent plots together. Clear invalid plots when the roots reach or cross the boundary.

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
