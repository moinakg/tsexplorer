# Stochastic Process Explorer — Generalized AR(p) implementation plan

**Implementation plan for Codex CLI · Start with Phase 1 only.**

Keep AR(2) as the opening lesson. Generalize the R engine to finite AR(p) models and limit the interactive editor to AR(1) through AR(4). Each phase should leave a working application that the learner can try locally.

## How to work through this plan

From the repository root in WSL2, give Codex this prompt for the first session.

> Read AGENTS.md and docs/tasks/generalized-ar-explorer.md. Implement Phase 1 only. Inspect my working tree first, preserve my local changes, run the phase checks, update the handoff and stop for review. Do not commit or push.

After reviewing a phase, use the same prompt with the next phase number. To resume unfinished work, name the same phase and ask Codex to continue from the recorded checks.

- [x] Phase 1 — Generalized AR(p) engine, explorer naming and dynamic model badge
- [x] Phase 2 — Shared factor representation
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

**Deliverable** — Support one real root, two real roots or a complex conjugate pair in Stochastic Process Explorer. Keep Root Geometry as the panel title, the original AR(2) pair as the default and the interactive order limit at two. Preserve Phase 2’s general R engine and factor protocol.

Use [dcc28f3](https://github.com/moinakg/tsexplorer/commit/dcc28f38c38728d7f3d5ea936a625e0024bdd6bb) as the review baseline. Work through 3A–3E in order. Leave a runnable app after each increment. When asked for one increment, complete its checks, update [development status](../development-status.md) and stop there. Keep the Phase 3 checklist open until all five pass.

### Phase 2 review findings

| Finding | Reproduction or risk | Address in |
| --- | --- | --- |
| 1. Delayed spectral error | An earlier error arriving during the 75 ms debounce can revert a new Parzen lag of 75 to 50. | 3E |
| 2. Pair-only rendering | Real-root replies omit the conjugate-only fields. Formatting undefined values throws, and the equation currently forces a negative second coefficient. | 3A and 3D |
| 3. Configuration dead end | With a maximum order of two and a minimum of one factor, add/remove alone cannot replace the opening pair with a real root. | 3B and 3C |
| 4. Near-unit burn-in | The legacy 1,500-step history may be insufficient for finer radius inputs such as 1.0001. | 3B and 3E |

### 3A — Extract the root editor and generalize rendering

- [x] Load `www/roots.js` through `asset_url()` in [app.R](../../app.R) before [lab.js](../../www/lab.js). Move geometry, hit testing and root input handling there. Keep one owner for shared state and outgoing requests. Reuse [model-requests.js](../../www/model-requests.js) for revisions, model identity and pending batches. Keep the visible controls unchanged in this increment.
- Consume the ordered factor collection from [model.R](../../model.R). Normalize scalar AR(1) coefficients and positions to arrays at the browser boundary. Preserve intermediate zeros and signed coefficients. Derive markers and table rows per factor instead of assuming two conjugate rows. Show signed real roots and reciprocals, or radius, signed angles and reciprocal magnitude for a pair.
- Remove unconditional access to pair-only fields throughout rendering, including spectrum markers and decay text. Handle absent frequencies, periods and empty peak results. Keep axes equally scaled and preserve conjugacy when dragging either member.
- **Check** — Exercise actual rendering code with an AR(1) scalar 0.8, opposite real roots with coefficients [0, 0.64], repeated roots, a conjugate pair and paused results. Assert correct rows, no exceptions and no nonfinite canvas coordinates. Verify the opening plots, badge and one request per committed edit.

### 3B — Add a configuration selector and AR(1) controls

Work through 3B.1–3B.5 in order. Keep the app runnable after each increment. When asked for one increment, run its checks, update [development status](../development-status.md) and stop. Mark 3B complete only after all five pass.

#### Phase 3A review findings

| Finding | Reproduction or risk at [46c8ce2](https://github.com/moinakg/tsexplorer/commit/46c8ce2) | Address in |
| --- | --- | --- |
| A. Pair-only controls | With a synthetic real root of −1.25, **Try radius 1.05** calls `setPair()` and submits a pair at 1.05 and ±60°. This becomes reachable when AR(1) is enabled. | 3B.2, 3B.4 |
| B. Competing edits | Drag to radius 1.00 and angle 90°, then set the slider to 1.05 before releasing. Pointer release submits the stale 1.00 preview over the newer edit. | 3B.1 |
| C. Request coverage | `show()` in [root-rendering.js](../../tests/root-rendering.js) changes the pair angle and injects a fixture with the same revision. A real-root reply can pass even if the browser sent a pair. | 3B.5 |

#### 3B.1 — Editor state and drag lifecycle

- [x] Add a shared `cancelDrag()` in [roots.js](../../www/roots.js). Clear preview ownership before releasing pointer capture and restore controls from committed factors. Keep [lab.js](../../www/lab.js) responsible for model commits and requests.
- Capture the new control value before restoring the controls. Apply it to the committed model so unrelated preview values cannot leak into the edit. Cancel active drags on slider or numeric edits, sign or configuration changes, presets, Reset and programmatic factor replacement.
- **Check** — Reproduce B from the opening pair. Expect one slider request at 1.05 and the committed 60° angle. Late move, release and capture-loss events must have no effect. Verify ordinary dragging still submits once on release and cancellation submits nothing.

#### 3B.2 — Configuration selector

- [ ] Add a keyboard-accessible selector for **One real root**, **Two real roots** and **Complex conjugate pair**. Enable the single and pair choices now. Enable the two-real-root choice in 3C. Replace the factor collection atomically, with no empty or over-order intermediate request.
- Use +1.25 for a new single root and radius 1.25 at ±60° for the opening pair. Retain the accepted seed on configuration edits. A genuine model change starts a fresh ensemble. Pure selection or display changes preserve paths and pins.
- Guard pair-only handlers, including `readPair()` and **Try radius 1.05**, before enabling AR(1). Hide unsupported controls until their real-root behavior is available. Allow model-type changes only through explicit configuration choices, model presets or Reset.
- **Check** — Switch from the opening pair to one real root and back using the keyboard. Inspect each outgoing collection. Repeat during a drag and verify that releasing the old pointer cannot restore the previous configuration.

#### 3B.3 — Signed real-root editing

- [ ] Constrain real-root drags to the real axis. Provide explicit sign selection, positive magnitude, synchronized slider and numeric entry, and keyboard controls. Prevent zero and invalid intermediate submissions. Show inside, boundary and outside states for both signs. Clear unavailable stationary outputs while keeping geometry editable.
- **Precision policy** — Retain magnitudes 0.80–1.80 in 0.01 steps and pair angles 15–165° in whole degrees. Apply the same rules to dragging, sliders, numeric entry and server-side editor validation. Explain off-step inputs. Keep the general engine independent of editor precision. Preserve the original pair’s 1,500-step baseline and use the existing adaptive policy for real factors. If finer entry is introduced later, validate persistence-based burn-in before allowing it, preserving retained shocks and Z.
- **Check** — Try both signs at magnitudes 1.25, 1.01, 1.00 and 0.99. Verify synchronized controls, stable factor ID and recovery across the boundary. Reject zero, blank input and 1.0001 without changing the committed model. Exercise server validation directly as well.

#### 3B.4 — Context-sensitive teaching interface

- [ ] Adapt the shortcut, instructions, labels, status and preset descriptions to the active configuration. Hide angle controls and pair-specific prompts in real mode. Explain persistence for a positive root and alternating correlations for a negative root. Identify presets that switch models.
- **Check** — The 1.05 shortcut must preserve the real root’s sign and ID (−1.25 → −1.05 and +1.25 → +1.05) or the pair’s committed angle. Check the badge, pause message, linked plots and Reset. Restore the original pair controls and teaching text when switching back.

#### 3B.5 — Request round trips and regression tests

- [ ] Retain the existing renderer fixtures. Add tests that drive the actual controls, inspect the outgoing Shiny model payload and generate the corresponding R reply from those factors. Match the revision and verify the rendered result. Assert factor count, ID, type, signed value or radius and angle, accepted seed and badge at each step.
- Exercise opening pair → +1.25 → −1.25 → −1.05 via shortcut → −1.00 (paused) → −1.01 (recovered) → opening pair. Test Reset separately from a changed model. Require one request per committed model change and none for previews, rejected edits, stale releases or display-only changes. Check fresh ensembles on model changes and retained paths and pins on display-only changes.
- **Check** — Switch directly from the opening pair to AR(1) and back. Test ±1.25, ±1.01, ±1, ±0.99, zero and an off-step magnitude of 1.0001. Verify φ = 1/r, ρ(k) = φᵏ and γ(0) = σ²/(1−φ²) for stationary AR(1). Confirm the badge, pause, recovery and Reset.
- Run `Rscript tests/check.R`, `node tests/root-rendering.js`, `node tests/request-ordering.js`, `node tests/selection.js` and any new tests. Start Shiny with `bash run.sh` and verify the sequence in a connected browser, including the opening coefficients (0.8, −0.64), seed changes and linked plots. Record checks run and any gaps.

### 3C — Edit two real roots independently

- [ ] Enable every transition among the three configurations. Provide Add real root, Add conjugate pair, select and remove actions wherever legal. Offer direct replacement through the selector when an addition or removal would violate the order limits.
- Preserve a retained factor’s ID when adding or removing its neighbor. Let learners select coincident roots separately from the list and identify the active factor by label as well as color. Keep drag ownership stable through overlap and crossing.
- **Check** — Traverse all six directed transitions. Move two roots together, separate them and cross them. Confirm IDs, order and multiplicity. Test opposite signs, repeated factors and one invalid stationary root. Reordering or selecting factors during a delayed +50 must preserve the batch, existing paths and pinned seed.

### 3D — Generalize equations, frequency markers and lessons

- [ ] Format the lag polynomial and difference equation from the full coefficient vector. Respect each sign, suppress negative zero and keep lag indices when omitting zero terms. For roots +1.25 and −1.25, verify Φ(B) = 1 − 0.64B² and Xₜ = 0.64Xₜ₋₂ + aₜ. The badge must still read AR(2).
- Show per-factor decay magnitudes and system frequencies. Positive real roots correspond to zero frequency with no finite period, negative real roots to 0.5 cycles per observation with period 2, and a conjugate pair to ±θ/360 for θ in degrees. Keep the nonnegative system markers distinct from the strongest theoretical spectral peak and sample estimate. Leave the full multi-peak display to Phase 7.
- Update active-model labels, ensemble comparisons, hints, accessibility text and explanations. Keep the upper badge tied to the accepted AR model when the lower process changes. Explain positive persistence, alternation and repeated roots. Show conjugacy guidance only when applicable.
- Add the presets below. Existing pair-specific spectral exercises must restore their complete pair configuration when invoked from real-root modes. Reset must restore the full opening collection, seed 35, Parzen lag 50 and default views. Avoid mutating only the first factor.

| Preset | Lag roots | Lesson |
| --- | --- | --- |
| Positive persistence | +1.25 | Positive exponential decay |
| Negative persistence | −1.25 | Alternating correlations |
| Near unit root | +1.01 | Slow decay |
| Two positive roots | +1.10, +1.80 | Two decay rates |
| Opposite signs | +1.20, −1.20 | Even-lag dependence |
| Repeated root | +1.25 twice | Repeated-root behavior |
| Original AR(2) | Radius 1.25, angles ±60° | Damped oscillation |

**Check** — Run every preset from a different configuration. Verify equations, signs, AR(1) maxima at zero or Nyquist, both endpoint markers for opposite roots, linked diagnostics, ensemble state and the original guided experiments.

### 3E — Fix spectral edit ordering and complete regression checks

- [ ] Invalidate older spectral edits immediately when the user changes method or bandwidth, before the debounce timer fires. Capture the intended selection and edit ID for dispatch. Check model revision, edit ID and current selection before applying either a success or a failure. Only a current failure may restore the last accepted settings. Keep genuine error recovery and retry available.
- **Regression** — Begin with accepted Parzen lag 50 and an older edit in flight. Move the slider to 75. Deliver the old failure within 75 ms, then flush the timer. Assert the displayed and dispatched lag remains 75. Repeat with a stale success, a method switch and Reset. Test a current failure separately. Use controlled timers or deterministic handlers.
- Run `Rscript tests/check.R`, `node tests/selection.js`, `node tests/request-ordering.js`, new renderer and spectral tests, and `node --check` on changed scripts. Verify the seed-35 fixture, paired shocks, walk and Z, near-unit initialization, stale-response rejection and absence of duplicate listeners.
- In live Shiny, check all configurations at desktop and narrow widths. Exercise keyboard-only navigation, numeric validation, dragging, pinning, +10, +50, Keep latest only, boundary recovery, all lower views and Reset. Record touch and screen-reader checks separately if available.
- Update the README, relevant design notes and development status with verified behavior, commands, failures and skipped checks. Mark completed checklist items only after verification. **Stop for review before Phase 4.**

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
