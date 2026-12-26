# Stochastic Process Explorer — Generalized AR(p) implementation plan

**Implementation plan for Codex CLI · Start with Phase 1 only.**

Keep AR(2) as the opening lesson. Generalize the R engine to finite AR(p) models and limit the interactive editor to AR(1) through AR(4). Each phase should leave a working application that the learner can try locally.

## How to work through this plan

From the repository root in WSL2, give Codex this prompt for the first session.

> Read AGENTS.md and docs/tasks/generalized-ar-explorer.md. Implement Phase 1 only. Inspect my working tree first, preserve my local changes, run the phase checks, update the handoff and stop for review. Do not commit or push.

After reviewing a phase, use the same prompt with the next phase number. To resume unfinished work, name the same phase and ask Codex to continue from the recorded checks.

- [x] Phase 1 — Generalized AR(p) engine, explorer naming and dynamic model badge
- [ ] Phase 2 — Shared factor representation
- [ ] Phase 3 — Real roots, AR(1) and both AR(2) configurations
- [ ] Phase 4 — AR(3) and mixed dynamics
- [ ] Phase 5 — AR(4) and multiple oscillatory modes
- [ ] Phase 6 — Linked ACF and PACF
- [ ] Phase 7 — Multiple spectral peaks and resolution experiments
- [ ] Phase 8 — Validation, documentation and consolidation

### Rules for every phase

1. Read [AGENTS.md](../../AGENTS.md), [development status](../development-status.md), [README](../../README.md), [roadmap](../roadmap.md), [design](../architecture/high-level-design.md), [MVP scope](../product/mvp-feature-set.md) and relevant [decisions](../decisions/README.md). Check `git status` and the current code and tests. Preserve local work, including any newer ergodicity or nonstationary ensemble features.
2. Confirm the prerequisite behavior exists. Summarize the proposed change and run baseline checks before editing. Implement only the selected phase. Keep statistics in testable R functions, Shiny state session-local and browser interaction in JavaScript. Prefer base R and `stats`.
3. Extend [tests/check.R](../../tests/check.R). Run `Rscript tests/check.R` and check changed JavaScript with `node --check`. Run `bash run.sh` and open http://127.0.0.1:3838/ in Windows. Verify a live Shiny connection, plots and interactions. An HTTP 200 alone is insufficient.
4. Check the opening coefficients (0.8, −0.64), radius 1.05, angle 30°, reseeding, dragging inside the circle, radius exactly 1 and Reset. Check that model changes clear obsolete ensemble state and display-only changes preserve it. Test existing guided lessons and any newer modules touched.
5. Record changes, checks run, failures, skipped checks, unresolved issues and the next small step in [development status](../development-status.md). Update relevant design notes. Check off the phase above only when its acceptance checks pass. A checked box records implementation completion, not approval to start the next phase.
6. Report changed files, test results and how to try the change. **Stop for review after each phase.** Do not start another phase, commit or push unless the user explicitly requests it.

## Review issues for Codex

These findings refer to [the three-process baseline](https://github.com/moinakg/tsexplorer/commit/5ca81563eaf0d732c5f0a623dd278b936b8b64be). Recheck each against the working tree before editing. Check off an item only after its verification passes and record the evidence in [development status](../development-status.md). Issues 1 and 2 belong to Phase 1. Issues 3 and 4 are follow-ups and do not block Phase 1.

### 1. Preserve paired random inputs when burn-in changes

- [x] **Phase 1 · Reproducibility risk.** In [R/simulation.R](../../R/simulation.R), the burn-in determines which draws become retained shocks and which draw supplies Z. An adaptive burn-in could silently change both comparison processes during a root edit.
- **Check:** Hold seed 35 and length 500 fixed. Compare burn-ins of 1,500 and 3,000, then repeat with a different AR order. Compare the retained shocks, Z, walk and random-level values exactly. Only the AR output may respond to the altered filter or history.
- **Done when** the [paired simulation requirements](#preserve-the-three-paired-processes) pass, including the original seed-35 fixture and batch equivalence.

### 2. A redundant model request drops pending batch paths

- [x] **Phase 1 · Reproduced defect.** In [www/lab.js](../../www/lab.js), a same-model request can advance the revision while a batch is in flight. The browser then ignores the batch response.
- **Reproduce:** Start at radius 1.05 with seed 35 alone. Delay the +50 response and click Try radius 1.05 again. The original handlers retain only seeds 35 and 85.
- **Done when** the [request-ordering regression test](#protect-pending-batches-from-redundant-requests) retains all 51 seeds once each and stale replies cannot undo Reset or a genuine root edit.

### 3. Plot and cursor code assumes 500 observations

- [ ] **Before enabling variable-length controls · UI limitation.** [www/lab.js](../../www/lab.js) uses 499 for cursor positions and 500 for axes, bounds and lesson jumps. [app.R](../../app.R) also sets fixed slider limits and captions. The 500-path capacity is a separate setting.
- **Action:** Keep the Phase 1 UI at 500 observations. When exposing variable length, derive N from the retained series. Update axes, frequency grids, cursor mapping, slider bounds, histogram references, labels and lesson shortcuts together. Keep the ensemble size M independent of N.
- **Done when** short, default and long paths (for example N = 100, 500 and 1,000) select observations 1 and N at the plot edges, all synchronized readouts agree, shortcuts stay in range and the path cap is unchanged.

### 4. Separate root editing from the growing browser controller

- [ ] **Phase 3 · Maintainability.** [www/lab.js](../../www/lab.js) coordinates root dragging, rendering, lessons, ensemble state and Shiny requests. Adding multiple factor types here would make edits harder to isolate.
- **Action:** As the factor editor lands, extract root geometry, hit testing and input handling into `www/roots.js`. Keep one owner for shared state, revisions and outgoing model requests. Load the module through the existing asset helper in [app.R](../../app.R). Defer unrelated extractions.
- **Done when** dragging either conjugate, editing a real root, keyboard input and Reset work without duplicate event handlers or redundant requests. Rerun the batch regression and check path pinning and spectral edits.

## Phase 1 — Generalized AR(p) computational engine

**Deliverable** — Add `R/ar_model.R` and use it behind the current AR(2) workflow. Preserve existing controls, message fields, seed behavior and opening plots. Limit visible changes to the names and badge below. First identify hard-coded AR(2) assumptions in [model.R](../../model.R), [app.R](../../app.R), [lab.js](../../www/lab.js) and the tests.

### Explorer naming and dynamic model badge

- Keep **Time Series Explorer** as the project name. Remove the static `/ AR(2)` suffix from the project label in [app.R](../../app.R). Set the main heading to **Stochastic Process Explorer**.
- Title the root-editing panel **Root Geometry**. Keep the lag-polynomial convention explicit in the canvas description or caption, alongside the drag and slider instructions.
- Place a compact, accessible text badge near the main heading. Label it as the upper model and display `AR(p)` with the actual order substituted, for example `AR(2)`. Derive the order from the accepted model's coefficient count, including any zero intermediate coefficients. Handle a single coefficient even if Shiny serializes it as a scalar.
- Update the badge through the existing revision-checked model result handler in [lab.js](../../www/lab.js). Keep the order visible when stationary plots pause. The lower process selector, pinned path, spectral settings and reseeding must not change the model label. Do not add a server request or expose an order selector in Phase 1.

### Conventions and interface

Use the lag polynomial Φ(B) = 1 − Σ φₖBᵏ, so Φ(B)Xₜ = aₜ with zero-mean innovations of variance σ². Display lag-polynomial roots zⱼ. A causal stationary model requires every |zⱼ| > 1. Document the distinction between roots and reciprocals. Keep the editor order limit out of the engine.

Suggested pure R interface, with argument validation and documented return values:

```r
ar_coefficients(roots)
ar_roots(phi)
ar_stationary(roots, tolerance = 1e-8)
ar_variance(phi, innovation_variance = 1)
ar_acf(phi, lag_max = 30)
ar_density(phi, frequency, innovation_variance = 1)
ar_simulate(phi, n = 500, seed, innovation_variance = 1, burn_in = NULL)
ar_spectral_peaks(phi, innovation_variance = 1)
```

- **Polynomial construction.** Multiply factors of Φ(B) = ∏(1 − B/zⱼ). A signed real root r contributes 1 − B/r. A pair r exp(±iθ) contributes 1 − 2 cos(θ)B/r + B²/r². Negate the nonconstant polynomial coefficients to obtain φ. Convert degrees to radians once. Reject zero or nonfinite roots, unmatched conjugates and significant imaginary residuals. Accept repeated factors.
- **Root recovery.** Use `polyroot(c(1, -phi))` where appropriate. Classify outside, boundary and inside separately with a documented tolerance. Retain supplied roots for classification and editing when available. Repeated roots can split numerically during recovery.
- **Variance and ACF.** Solve the Yule–Walker system for γ(0)…γ(p). Use γ(0) = Σ φⱼγ(j) + σ² and γ(k) = Σ φⱼγ(|k−j|) for k = 1…p, summing over j = 1…p. Check conditioning, finiteness and positive variance. Use `stats::ARMAacf` for theoretical correlations. Skip stationary calculations for invalid configurations and preserve any separate nonstationary lesson.
- **Density.** Evaluate f(ν) = σ² / |1 − Σ φₖ exp(−2πiνk)|². Retain two-sided normalization, display 0 to 0.5 cycles per observation without doubling and convert linear power to dB only for display. Reuse [R/spectral.R](../../R/spectral.R).
- **Simulation.** Keep recursive filtering and configurable sample length and innovation variance in the engine. Preserve the 500-observation AR(2) interface, all existing Shiny message fields and the upper plots for the latest AR(2) realization. Defer the factor editor and higher-order UI to later phases.
- **Peaks.** Find candidate local maxima on a dense grid, refine with bounded optimization, check both endpoints against their neighborhoods and deduplicate within a documented tolerance. Return frequencies, periods and linear densities, with no finite period at zero. Test close peaks and document resolution limits. Preserve the old analytical AR(2) peak as a test oracle. Adapt the collection to the current single-peak UI until Phase 7.

### Preserve the three paired processes

Use [commit 5ca81563](https://github.com/moinakg/tsexplorer/commit/5ca81563eaf0d732c5f0a623dd278b936b8b64be) and [decision 004](../decisions/004-ergodicity.md) as the regression baseline. Inspect [R/simulation.R](../../R/simulation.R) and [R/ensemble.R](../../R/ensemble.R) before changing the engine.

1. Capture the opening fixture before refactoring. With seed 35, the original code draws 2,000 standard Gaussian shocks, filters them with coefficients (0.8, −0.64), discards the first 1,500 outputs and retains 500 observations. The next independent Gaussian draw is the path level Z. Preserve all three baseline paths and Z exactly.
2. Separate random input generation from AR filtering. For each seed, share the retained unit Gaussian shocks across the AR process, the zero-start random walk and the random-level process. The walk accumulates only retained shocks. The random-level process adds one fixed Z to those same shocks. Apply any AR-specific innovation scaling only to the AR inputs.
3. For a fixed seed and sample length, changing coefficients, root configuration, order or burn-in must leave the retained shocks, Z, walk and random-level values unchanged. If adaptive burn-in needs extra history, prepend deterministic shocks without shifting the retained draws or Z. Document numerical limits and test convergence near repeated and near-unit roots.
4. Keep batches deterministic. Every path and level in a batch must equal the corresponding single-seed result. Preserve the latest path as the source of the upper diagnostics.

### Protect pending batches from redundant requests

Fix the request-ordering bug in [lab.js](../../www/lab.js). Starting with one path at radius 1.05 and seed 35, click **+50**, then **Try radius 1.05** again before the batch returns. The redundant single-path request can supersede the batch and leave only seeds 35 and 85.

- Suppress redundant model updates without dropping intentional batch additions. Keep revision checks for stale responses.
- Define cancellation behavior for Reset and genuine model changes. A late response must never repopulate an obsolete ensemble or overwrite the new selection.
- Add a deterministic regression test with delayed responses. The unchanged-model case must retain all 51 seeds from 35 through 85 exactly once, with seed 85 latest. Also test Reset and an actual model change while a batch is pending.

### Phase 1 acceptance

- Verify the project label, main heading, Root Geometry panel and a single AR(2) badge on startup and Reset. Check narrow and desktop layouts for overlap with Reset. Switch the lower view to Random walk and Random level + noise, then cross the unit circle. Confirm the badge still identifies the upper AR(2) model.
- Test badge formatting with AR(1) through AR(4) fixtures independently of the current editor, including a zero intermediate coefficient. Verify stale responses cannot overwrite a newer badge.
- Preserve the original AR(2) results and interactions apart from the batch fix. Validate orders 1–4 and selected higher orders, polynomial signs, round trips with multiplicity, repeated roots, variance, spectral integration, invalid inputs and boundary cases.
- Add regression tests for the seed-35 fixture, paired-input invariants across models and burn-in lengths, configurable sample length and batch equivalence for all three processes.
- Run `Rscript tests/check.R`, `node tests/selection.js`, the new request-ordering test and `node --check` on each browser script. Record the exact commands and results.
- In the running app, verify all three processes across Ensemble, Ergodicity and Process comparison where applicable. Check selection, pinning across additions, Follow latest, +10, +50, Keep latest only, guided experiments, boundary transitions and Reset. Confirm lower-view switches preserve the latest upper AR(2) plots.
- Report any baseline differences and skipped checks. Update [development status](../development-status.md) and stop for review before Phase 2. Do not commit or push implementation changes unless requested.

## Phase 2 — Shared factor representation

**Deliverable** — Represent one model as an ordered collection of stable factor IDs across R, Shiny and JavaScript. Keep the introductory UI unchanged.

```json
{
  "factors": [
    {"id": "A", "type": "complex_pair", "radius": 1.25, "angle_degrees": 60},
    {"id": "B", "type": "real", "root": 1.10}
  ],
  "innovation_variance": 1,
  "seed": 35,
  "n": 500
}
```

This example is AR(3). Factor A alone is the existing default. Count each real root once and each conjugate pair twice, including multiplicity. Derive coefficients and stationarity from the factors. Never round-trip the editor through numerical root recovery.

Validate IDs, types, finite parameters, legal angle and radius ranges, order, seed and sample size on the server. Preserve revision checks, session isolation, batch limits and reuse of the saved realization for spectral edits. Keep request bounds separate from the R mathematics.

### Phase 1 review findings to address in Phase 2

Use [3293c8e](https://github.com/moinakg/tsexplorer/commit/3293c8e831d4ce213e50bd561b4c54b5a0211d4a) as the regression baseline. Implement the shared representation behind the current AR(2) controls. Exercise other orders through fixtures. Leave the graphical factor editor for Phase 3.

#### 1. Validate the model once and reuse it

The current coefficient-based functions recover roots for variance, ACF, density, peak detection and each simulated path. A 50-path request can repeat root recovery 54 times. Repeated roots can also split numerically during recovery.

- Build one validated R model from the supplied factors. Retain stable IDs and display order, original lag roots with multiplicity, coefficients, derived order, per-root positions, overall stationarity and innovation variance. Keep seed, sample length and request revision separate from factor identity.
- Classify the supplied geometry directly using the engine's tolerance. Pass the validated model to the calculations and every path in a batch. Keep standalone coefficient-based functions available for callers without factors. Never trust a client-supplied validation flag or derived coefficients.
- Keep the opening AR(2) lesson's 1,500-step history. Document how other configurations select automatic burn-in without shifting retained shocks or Z. Preserve the paired walk and random-level process. If a spectrum has no isolated peaks, display an unavailable peak and period without indexing an empty result.

**Verify** — Instrument root recovery in a test. A factor-based +50 request should make zero calls to `ar_roots()`. Compare results with the standalone functions for well-conditioned fixtures. Test repeated and coincident factors, reordering, intermediate zero coefficients and the seed-35 baseline. Check empty peak handling separately.

#### 2. Recover from validation and numerical failures

The current Shiny handler can exit without a reply, leaving the browser pending. A stationary model can also have an ill-conditioned Yule–Walker system. Preserve the numerical safeguards and distinguish these outcomes.

| Outcome | Required behavior |
| --- | --- |
| Stationary and reliable | Render the new results normally. |
| Stationary but numerically unreliable | Keep the stationary classification, show a numerical warning and mark affected results unavailable. |
| Boundary or inside the unit circle | Identify the root position and pause causal stationary calculations. |
| Invalid factor payload | Reject the edit with a specific validation message and allow correction. |

- In [app.R](../../app.R), return a structured failure for rejected requests and numerical exceptions. Include the request revision, a machine-readable category and a learner-facing message. Use a request identifier that remains available even when factor validation fails. Avoid silent validation exits for requests awaiting a reply.
- In [model-requests.js](../../www/model-requests.js) and [lab.js](../../www/lab.js), ignore stale errors just like stale successes. For the current failure, clear pending state, unlock editing and Reset, preserve editable geometry and allow a same-input retry. Do not advance the accepted seed or append partial paths. Clear or label stale outputs and prevent spectral edits from using a trace from another model.

**Verify** — Test malformed factors, an exact unit root, an inside root and a forced solver failure for a stationary model. Use four real roots at +1.01 as a conditioning stress case. Do not depend on a particular platform's condition estimate for the error-handler test. Verify retry, correction, Reset and a stale failure arriving after a newer request. A rejected model must not terminate the Shiny session.

#### 3. Compare model content when suppressing duplicate requests

Replace the radius-and-angle comparison with a canonical representation of the mathematical factors. Normalize validated numeric values and units, sort a copy by factor type and parameters, and retain duplicates. Include signed real roots, pair radii and angles, and innovation variance. Exclude IDs, selection, colors and display order. Preserve those separately for editing. Avoid rounding distinct nearby roots into one.

| Action | Expected behavior |
| --- | --- |
| Select, recolor or reorder factors | Preserve the ensemble, pinned path, seed and in-flight batch. Send no simulation request. |
| Change a root, multiplicity, factor type or innovation variance | Start a new ensemble for the changed model. Supersede obsolete requests using revisions. |
| Change estimator, bandwidth or scale | Reuse the accepted realization. Request only the spectral calculation when needed. |
| Add paths, reseed or Reset | Honor the explicit action even for identical factors. Reset supersedes pending work. |

Track sample length separately for simulation compatibility. Never combine paths of different lengths. Distinguish the pending request from the last accepted model so a failure cannot suppress a retry.

**Verify** — Extend [tests/request-ordering.js](../../tests/request-ordering.js). Reorder equivalent factors during a delayed +50 request and retain seeds 35–85 exactly once. Test distinct IDs for coincident factors, adding or removing one repeated factor, variance changes, genuine edit cancellation, stale replies and same-model Reset. Verify display-only edits preserve the pinned path.

### Phase 2 acceptance

**Acceptance** — Reordering factors leaves the process unchanged within tolerance. Crossing or coincident factors remain distinguishable by ID. Reject malformed requests. Reproduce the initial model, ensemble and spectral controls through the new representation.

Run `Rscript tests/check.R`, `node tests/selection.js`, `node tests/request-ordering.js` and syntax checks for changed browser scripts. In live Shiny, verify the upper badge, Parzen default at lag 50, paired ensembles, spectral edits, boundary pause, failure recovery and Reset. Record results and any skipped checks in [development status](../development-status.md). Stop for review before Phase 3.

## Phase 3 — Real roots and AR(1)

**Deliverable** — Introduce a factor editor for one real root, two real roots or a conjugate pair. Keep the existing pair as the default. Limit the UI to order two during this phase.

- Provide Add real root, Add conjugate pair, select and remove actions. Show the derived order and each factor's signed root or radius, angle and reciprocal. Keep at least one factor.
- Constrain real-root drags to the real axis. Allow explicit sign selection and positive magnitude so crossing zero never creates an invalid root. Support exact numeric entry and keyboard operation alongside sliders.
- Preserve conjugacy when dragging either complex root. Keep both axes equally scaled. Show boundary and inside-circle states clearly and clear invalid stationary results.
- Support selecting coincident factors from the factor list. Preserve the identity of a selected factor during edits.

| Preset | Lag roots | Lesson |
| --- | --- | --- |
| Positive persistence | +1.25 | Positive exponential decay |
| Negative persistence | −1.25 | Alternating correlations |
| Near unit root | +1.01 | Slow decay |
| Two positive roots | +1.10, +1.80 | Two decay rates |
| Opposite signs | +1.20, −1.20 | Even-lag dependence |
| Repeated root | +1.25 twice | Repeated-root behavior |
| Original AR(2) | Radius 1.25, angles ±60° | Damped oscillation |

**Acceptance** — For AR(1), verify φ = 1/r, ρ(k) = φᵏ and γ(0) = σ²/(1−φ²). Check spectral concentration at zero and Nyquist for positive and negative φ respectively. Verify repeated-root selection, linked plots and Reset.

## Phase 4 — AR(3) and mixed dynamics

**Deliverable** — Raise the editor limit to three. Support three real roots, including repetitions, or a real root with a conjugate pair. Add a collapsible **Model mathematics** section with color- and ID-linked factors, factorized and expanded polynomials, the difference equation and stationarity classification.

Use this exact regression example with a real root of 1/0.95 and the opening conjugate pair. Round only for display.

```text
(1 − 0.95B)(1 − 0.8B + 0.64B²) Xₜ = aₜ
(1 − 1.75B + 1.4B² − 0.608B³) Xₜ = aₜ
Xₜ = 1.75Xₜ₋₁ − 1.4Xₜ₋₂ + 0.608Xₜ₋₃ + aₜ
```

### Guided experiments

1. Hold the pair at radius 1.25 and ±60°. Move the positive real root from 1.80 to 1.01. What changes in low-frequency power, the ACF and the realization?
2. Move a negative real root toward −1. Why does power concentrate near Nyquist?
3. Move the positive root to +1. Explain the factor (1−B) and differencing. Connect to the nonstationary lesson if available. A unit-root process with other AR factors need not be a simple random walk.
4. Compare time-average convergence for stationary roots at different distances from +1. Relate this to the ergodicity lesson if present. Explain why slow convergence alone does not establish nonergodicity.

**Acceptance** — Verify the expansion, variance and spectrum independently. Check both real-root signs and independent editing of factors. Verify boundary transitions clear stale results and preserve existing ensemble and ergodicity workflows.

## Phase 5 — AR(4) and multiple oscillatory modes

**Deliverable** — Raise the editor limit to four. Support four real roots, two real roots with one pair, or two conjugate pairs, including repeated factors.

- Disable additions that would exceed four roots. Explain the limit. Assign stable, distinguishable colors and labels. Highlight the active factor in the editor and plot. Support independent numeric editing and overlapping roots.
- Show each pair's signed angles and frequencies ±θ/(2π), with positive period 2π/θ. Mark positive real roots at zero and negative ones at 0.5 cycles per observation. Represent zero frequency as having no finite period.
- Provide distinct controls for factor frequencies and theoretical peaks. Keep close and coincident markers legible. Avoid assuming one peak per factor.

| Pair | Radius | Angle | Positive frequency | Period |
| --- | ---: | ---: | ---: | ---: |
| A | 1.05 | ±30° | 0.08333 | 12 |
| B | 1.10 | ±90° | 0.25000 | 4 |

**Acceptance** — Construct each configuration, drag either pair independently, check polynomial coefficients and verify both frequency labels against the fixture. Test coincident factors, desktop and narrow screens, keyboard operation and Reset to AR(2).

## Phase 6 — Linked ACF and PACF

**Deliverable** — Compare sample and theoretical partial autocorrelations alongside the ACF using the same realization and model.

```r
# Suggested implementations inside ar_pacf() and sample_pacf()
stats::ARMAacf(ar = phi, lag.max = lag_max, pacf = TRUE)
stats::pacf(series, lag.max = lag_max, plot = FALSE)
```

Start PACF at lag 1 and ACF at lag 0. Default to 30 lags, with a shared adjustable limit below the sample length. Provide independent toggles for sample PACF, theoretical PACF, approximate bounds and an order marker after lag p. Reuse sample/theory colors and accessible labels.

Add a collapsible explanation of partial correlation after linear adjustment for intervening observations. Explain why theoretical PACF cuts off after p while sample PACF fluctuates. Label ±1.96/√N as approximate pointwise references beyond the true AR order under appropriate assumptions. Isolated spikes can arise by chance. Avoid presenting the band as a simultaneous interval or an automatic order-selection rule.

**Experiments** — Compare AR(1) with AR(2), then AR(2) with AR(4). Reseed repeatedly and explore near-unit roots. Compare short and long realizations only if sample length is already adjustable.

**Acceptance** — Check that AR(1) has PACF φ₁ at lag one and zero thereafter. For genuine order p, verify the lag-p value equals φₚ and later values vanish within tolerance. Compare sample results with `stats::pacf()`. Reseeding changes only sample statistics. PACF display changes preserve paths, seed and spectral settings.

## Phase 7 — Multiple spectral peaks and resolution experiments

**Deliverable** — Display the full collection of theoretical maxima from Phase 1. Keep root frequencies, theoretical maxima and estimated peaks distinct in the plot, legend and summary.

- For each theoretical maximum report ID, frequency, period, linear density, dB and boundary classification. Handle zero frequency and Nyquist explicitly.
- Offer optional estimated peak highlighting with a documented prominence or separation rule. A noisy local maximum alone is insufficient evidence of a mode.
- Support **Auto visible** scaling based only on displayed curves and **Locked** limits across comparisons. Handle an empty selection, indicate clipping and make unlocking obvious. Hidden samples must not rescale visible theory.
- Reuse raw, Daniell, Parzen and Bartlett estimation. Smooth linear power before conversion to dB. Preserve seed, current sample and ensemble during estimation or display changes. Retain existing AR(2) exercises.

### Guided presets

Each entry gives radius and positive angle. Include its conjugate automatically.

| Experiment | Pair A | Pair B | Learner action and question |
| --- | --- | --- | --- |
| Separated frequencies | 1.05 at 30° | 1.10 at 90° | Compare markers, theoretical peaks, estimated peaks, ACF and realization. Where do the cycles show up? |
| Nearby frequencies | 1.03 at 60° | 1.03 at 75° | Compare the raw periodogram and all three smoothers on one sample. When do the peaks merge? |
| Dominant first mode | 1.03 at 45° | 1.30 at 120° | Hold angles fixed and vary radii. Which resonance dominates? |
| Dominant second mode | 1.30 at 45° | 1.03 at 120° | Reverse the radii. What changed while root frequencies stayed fixed? |
| Merging resonances | 1.10 at 60° | 1.10 at variable angle | Bring B from 105° toward 60°. When do the theoretical maxima merge? |
| Repeated pair | 1.10 at 60° | 1.10 at 60° | Compare a single pair with its squared polynomial factor. How do the ACF envelope and spectral concentration change? |

Distinguish loss of resolution in an estimate from merging maxima in the underlying model. Increasing Daniell span smooths more. Increasing Parzen or Bartlett lag bandwidth generally smooths less. Equal lag limits need not produce equally smooth curves. Let the learner observe the outcome for each seed without guaranteeing two visible sample peaks.

**Acceptance** — Test separated, overlapping, repeated and boundary maxima against independent numerical references. Confirm the number of peaks is computed from the density. Check marker deduplication, period labels, axis locking, hidden curves, estimator switching, no sample regeneration and the original AR(2) presets.

## Phase 8 — Validation, documentation and consolidation

**Deliverable** — Consolidate repeatable checks added throughout the earlier phases and document the verified behavior.

| Fixture | Cases |
| --- | --- |
| AR(1) | Positive, negative and near-unit |
| AR(2) | Two real, conjugate, repeated and opposite signs |
| AR(3) | Mixed factors and repeated real roots |
| AR(4) | Separated, nearby and repeated pairs, mixed and all-real configurations |
| AR(6) | Three conjugate pairs, engine only |
| AR(10) | Higher-order stationary example, engine only |
| Invalid inputs | Zero, nonfinite, unmatched conjugates and malformed factors |
| Boundaries | +1, −1 and complex unit roots, plus cases on both sides |

### Numerical checks

Check signs and factor expansion, root recovery with multiplicity-aware tolerances, stationarity, variance, ACF, PACF, spectral integration and peak locations. Verify seed reproducibility, batch versus single-path equivalence and ensemble moments. Use independent calculations and established R functions. Optionally compare with `tswge` after matching conventions, normalization, grids and bandwidth definitions. Keep optional validation packages out of runtime dependencies.

### Browser checks

Exercise add, remove, select, drag, exact numeric input, invalid edits, overlapping factors, keyboard navigation, rapid requests, boundary transitions and Reset. Verify session isolation in two browsers, ensemble clearing on model changes, preservation on display changes, estimator switching, all guided presets and responsive layouts. Record physical touch and assistive-technology coverage separately when tested.

### Module boundaries and documentation

Extract modules when justified by working code. Avoid empty placeholders or a wholesale rewrite.

| Location | Responsibility |
| --- | --- |
| `R/ar_model.R` | General AR mathematics |
| `R/spectral.R` | Reusable spectral estimators |
| `R/root_factors.R` | Factor validation and polynomial construction |
| `R/simulation.R` | Simulation and batch generation |
| `model.R` | Experiment orchestration |
| `app.R` | Shiny UI and session coordination |
| `www/roots.js` | Factor editing and geometry |
| `www/ensemble.js` | Ensemble calculations |
| `www/spectral.js` | Spectral controls and rendering |
| `www/lab.js` | Shared browser state and coordination |

Reconcile the README, AGENTS.md, development status, roadmap, high-level design and MVP feature set with the verified implementation. Add a numbered [decision record](../decisions/README.md) explaining the general AR(p) engine and AR(4) teaching limit. Preserve Apache 2.0.

**Acceptance** — Record passing checks, known limitations and unverified cases. Confirm the original AR(2) lesson still opens by default. Stop for final review.

## Deferred work

Leave MA and ARMA geometry, pole-zero cancellation, seasonal ARIMA, automated selection, graphical orders above four, fitting uploaded data, multivariate models and production deployment for separate tasks.
