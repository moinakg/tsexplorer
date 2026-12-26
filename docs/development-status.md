# Development status

**2026-12-26 · Local AR(2) editor · [Source baseline](https://github.com/moinakg/tsexplorer/commit/b38c602)**

## Current implementation

The prototype links a conjugate root pair, simulated realization, ACF and spectrum. Start in [app.R](../app.R) for Shiny coordination, [model.R](../model.R) for calculations and [lab.js](../www/lab.js) for interaction. The real-data lesson, recipe exchange and hosted deployment are planned.

## Generalized AR(p) Phase 3B.1 · Ready for review

Fast-forwarded from 46c8ce2 to b38c602. The opening pair and controls are unchanged. [Root editing](architecture/high-level-design.md#root-rendering) now cancels a drag when another edit or an accepted model reply replaces the preview. The controller still owns requests.

- The new regression test first reproduced the incorrect 90° angle in a radius request. After the fix, the radius and angle sliders, shortcut, preset, accepted reply, pointer cancellation and capture loss passed in `node tests/root-rendering.js`. The baseline and final runs of that suite, `Rscript tests/check.R`, `node tests/request-ordering.js` and `node tests/selection.js` passed. Changed scripts passed syntax checks and `git diff --check`.
- Ran `bash run.sh` and verified a connected Windows Chrome session. During a captured drag to radius 1.00 and 90°, dispatching a radius slider input sent exactly one request at 1.05 and 60°. Late movement, release and capture loss had no effect. Capture loss alone restored 1.25 and 60° with no request. Ordinary release sent one request at 1.00 and 90°.
- All 51 browser snapshots matched the previous baseline, including the opening coefficients, linked plots, angle 30°, reseeding, ensemble and display changes, guided exercises, boundary crossing and Reset. Physical touch and screen readers remain untested.

Stop for review. Phase 3B remains open. The next increment is 3B.2, the configuration selector and pair-only guards. Numeric and sign inputs follow in 3B.3. Full control-to-server round trips remain scheduled for 3B.5.

## Generalized AR(p) Phase 3A · Reviewed

The working tree started clean at 21eccc4, with the application at dcc28f3. [www/roots.js](../www/roots.js) handles root drawing, hit testing, pair input and root readouts. The visible controls are unchanged. The controller retains ownership of model requests. Root and spectrum rows follow the accepted factors, preserving signed coefficients, lag indices, repeated roots and scalar AR(1) replies. See the [rendering design](architecture/high-level-design.md#root-rendering).

- Passed `Rscript tests/check.R`, `node tests/selection.js`, `node tests/request-ordering.js`, `node tests/root-rendering.js`, syntax checks on browser scripts and the new test, and `git diff --check`. The sandbox initially blocked the renderer test’s Rscript child process. It passed outside the sandbox. The test exercises production handlers with R fixtures, checks table cells and rejects nonfinite canvas coordinates. Missing frequencies, periods and empty peaks are covered.
- Ran `bash run.sh` and connected Windows Chrome to http://127.0.0.1:3838/. All 51 recorded states matched the Phase 2 browser baseline, including canvas hashes, AR(2) badge, Parzen lag 50, opening coefficients, radius 1.05, angle 30°, reseeding, +10, +50, pinning, lower views, guided experiments, spectral edits, both sides of the circle, radius 1, keyboard Reset and a 375-pixel viewport.
- Additional Chrome checks observed zero requests during each drag and one on release for both upper and lower handles. One ArrowRight change produced one request. Injected real-factor fixtures in a disposable browser session showed signed ±1.25 AR(1) roots, opposite and repeated AR(2) roots, correct badges and rows, paused unit and inside states, and successful Reset without JavaScript errors or nonfinite coordinates.
- Review fixes passed the suites above and all 51 Chrome baseline comparisons. The Two markers preset starts at 30°. After a manual change to 72°, radius steps to 1.50, 1.80 and 1.05 kept the system frequency at 0.2000. A mixed Chrome fixture confirmed the revised heading distinguishes signed real reciprocals (−0.8000) from conjugate-pair magnitudes (0.8000 each). Reset restored the pair-only heading.
- Physical touch and screen readers remain untested. Real roots are fixtures only. The broader Phase 3 checklist remains open. The spectral debounce issue remains scheduled for 3E.

## Generalized AR(p) Phase 2 · Reviewed

Fast-forwarded a clean main from 3293c8e to 7ec3aa1. The only upstream change was the expanded [Phase 2 plan](tasks/generalized-ar-explorer.md). The visible editor remains the original AR(2) pair. The [README](../README.md#development-and-checks) includes an R example for a mixed model.

- [Root factors](../R/root_factors.R) preserve IDs, display order and multiplicity. The server builds one model from the submitted factors, ignoring client-derived results. The engine and paired simulations reuse it. Instrumentation counted 54 calls to ar_roots before the change and zero in a factor-based +50 request. The original 24 opening fields and 27 batch fields matched 3293c8e exactly.
- [Request handling](../R/model_requests.R) distinguishes validation failures, numerical warnings and nonstationary geometry. Retry uses a fresh revision without committing a failed seed. The [browser controller](../www/model-requests.js) compares the mathematical content independently of display metadata and checks length separately. The editor keeps 500 observations. See [design notes](architecture/high-level-design.md#shared-root-factors).
- **Checks passed.** Ran `Rscript tests/check.R`, `node tests/selection.js`, `node tests/request-ordering.js`, `node --check` on all four browser scripts and the ordering test, and `git diff --check`. Covered standalone equivalence, zero intermediate coefficients, coincident and crossing factors, reordered delayed batches, variance and length changes, stale replies, invalid requests, forced solver failure, empty peaks and saved-trace isolation. Four real roots at +1.01 produced a numerical warning while remaining stationary.
- **Live Shiny.** Ran `bash run.sh` and connected Windows Chrome at http://127.0.0.1:3838/. Checked 1440 and 375 pixels, the AR(2) badge, opening coefficients, Parzen lag 50, +10, +50, pinning, Follow latest, Keep latest only, paired views, all guided experiments, spectral edits, radius 1.05, angle 30°, reseeding, a drag inside, radius 1 and keyboard Reset. Switching lower views preserved the upper canvases. Reset reproduced opening pixels.
- **Recovery.** Injected malformed factors, the four-root stress case and an invalid spectral width into a disposable browser session. A rejected +50 preserved 11 paths at seed 45. Retry yielded 61 paths at seed 95 with seed 37 still pinned. Checked correction, stale failure after Reset and subsequent spectral edits in the same connected session.
- **Test corrections and limits.** An initial malformed-input test merged unnamed lists incorrectly. Replacing whole fields fixed the fixture. A strict comparison mixed a direct R double seed with a Shiny integer seed. Both direct and server comparisons matched with the original calling conventions. Empty peaks and other orders were checked through fixtures. Touch and screen-reader behavior remain unverified.

**Review correction.** Reversing the real factors 1.10, 1.25, −1.10 and −1.25 previously changed the selected spectral maximum between two tied endpoints. R now multiplies a canonically sorted copy and preserves the supplied factor IDs, root order and multiplicity for display. All 24 permutations of that model and all 24 of a second model with roots 1.05 through 1.08 gave identical coefficients, variance, peak selection and seed-35 paths. The tied endpoints consistently select zero. The R suite, both Node suites, browser syntax checks and live Windows Chrome regression checks passed. The AR(4) cases use R fixtures while the live editor remains AR(2).

Phase 2 was approved after review. Phase 3 would introduce graphical editing of real roots and AR(1).

## Generalized AR(p) Phase 1 · Reviewed

[Phase plan](tasks/generalized-ar-explorer.md) · The working tree started clean at a0c85a9. Only the plan differed from the 5ca8156 application baseline. The project is Time Series Explorer. The main heading is Stochastic Process Explorer and the editing panel is Root Geometry. The upper model badge counts the accepted coefficients, including intermediate zeros. The editor still opens with the original AR(2) pair and 500 observations.

- [R/ar_model.R](../R/ar_model.R) supplies coefficients, lag roots, stationarity, Yule–Walker variance, ACF, linear density, recursive simulation and local spectral maxima. The AR(2) adapter retains its original polar input and Shiny fields and presents the strongest peak. See [numerical conventions](architecture/high-level-design.md#finite-ar-engine).
- **Issue 1 verified.** Previously, increasing burn-in from 1,500 to 3,000 changed seed 35’s level from 0.099023 to −1.557466 and changed the walk. [R/simulation.R](../R/simulation.R) now fixes the retained shocks and Z before prepending extra history. Burn-ins of 0, 1,500 and 3,000 across AR(1), AR(2) and AR(3) preserved both comparisons exactly. Checked scaling, lengths 100, 500 and 1,000, single versus batch results, and convergence against twice the automatic history for near-unit and repeated roots.
- **Issue 2 verified.** The old unconditional send advanced the revision even when geometry was unchanged. [www/model-requests.js](../www/model-requests.js) now retains the in-flight batch. The delayed +50 test retained exactly seeds 35–85 at radius 1.05. A genuine edit cancels the batch and uses the last accepted seed. Reset cancels even at unchanged geometry. Stale responses cannot replace newer paths or badge text.
- **Baseline comparison.** Captured all three seed-35 paths before editing in [tests/fixtures/seed35.csv](../tests/fixtures/seed35.csv) and Z in the test. All paths, Z, coefficients, ACF, explicitly selected seven-bin Daniell spectra and message fields matched exactly. Absolute changes were 4.45e−16 or less in variance, 1.07e−14 or less in linear density, 5.33e−15 or less in dB, 2.22e−10 cycles per observation in peak frequency and 8.22e−9 observations in peak period.
- **Automated checks passed.** Ran `Rscript tests/check.R`, `node tests/selection.js`, `node tests/request-ordering.js`, `node --check www/ensemble.js`, `node --check www/ergodicity.js`, `node --check www/lab.js`, `node --check www/model-requests.js`, `node --check tests/request-ordering.js` and `git diff --check`. Covered orders 1–4, 6 and 10, independent factor integration, the previous AR(2) peak formula, nearby and endpoint peaks, invalid and boundary inputs and badge fixtures through AR(4). Early round trips exposed tiny imaginary residuals and split conjugates from polyroot. Recovery now reconciles numerical discrepancies and the repeated-factor fixtures pass.
- **Live checks passed.** Ran `bash run.sh` and connected headless Windows Chrome to http://127.0.0.1:3838/. Checked the heading and single badge at 1440 and 375 pixels, coefficients (0.8, −0.64), 1.05 radius, 30° angle, reseeding, +10, +50, the redundant radius click, pinned seed 37, Follow latest and Keep latest only. All three processes worked on Ensemble and Ergodicity. Process comparison showed AR(2) and the walk. Lower view changes preserved the upper canvases. Tried all four ensemble and five spectral lessons and verified display-only edits preserved paths. A first timed read preceded completion of a pending edit. Waiting for the controls to re-enable confirmed one path at seed 96 after cancellation. Dragging to 0.90 and setting 1 cleared stationary plots while keeping the badge. Keyboard Reset restored seed 35 and original canvas pixels.
- **Limits.** Recovery of highly repeated roots is sensitive to rounding. The solver rejects poorly conditioned systems. Automatic warm-up is heuristic and closely spaced peaks below grid resolution may be missed. Physical touch and screen readers were not tested. The fixed-length browser and root-controller extraction remain deferred as tracked in issues 3 and 4.

**Default estimator update.** Startup and Reset now use Parzen with maximum lag 50. This intentionally changes the opening sample estimate to 251 frequencies including zero and a seed-35 estimated peak of 0.168 cycles per observation. The realization and theory are unchanged. Explicit seven-bin Daniell still reproduces the original estimate exactly. The R suite, both Node suites, JavaScript syntax check and live Windows Chrome checks passed, including the guided presets, boundary pause and keyboard Reset.

**Phase 1 review fixes.** Reproduced the unmatched roots for two 1.25 and two 1.5 factors and the false interior peaks for AR(1) coefficients ±10⁻⁹. Recovery now verifies polynomial reconstruction and falls back to a real companion matrix when needed. The reported AR(4) case round-tripped with maximum coefficient error 4.45e−15 or less. Spectral comparisons use changes in the squared denominator, with unresolved steps skipped. The weak positive and negative cases returned only zero and Nyquist respectively. Tests also cover ±10⁻¹⁵ and a weak third lag. The opening peak period now differs from the original analytical baseline by 8.23e−9 observations or less.

R and both Node suites, browser script syntax checks and 100 additional AR(6) comparisons against direct density grids passed. Rechecked the live app in Windows Chrome at desktop and narrow widths, including the Parzen default, all spectral presets, lower processes, batch and selection behavior, radius 1.05, angle 30°, reseeding, boundary crossings and keyboard Reset. The opening canvases matched after Reset.

Phase 1 was approved after review.

## Earlier local verification

The explorer now explains the unit circle and conjugate radii. Its table retains both lag roots, reciprocal magnitudes and signed frequencies even when stationary plots pause.

On WSL2 with R 4.5.2 and Shiny 1.10.0, `Rscript tests/check.R` passed, including seed invariance of theory. The sandbox blocked socket creation. Running `bash run.sh` outside it on loopback returned HTTP 200 and headless Windows Chrome connected to http://127.0.0.1:3838/.

Chrome drew all four plots at coefficients (0.8, −0.64). Radius 1.05 raised the reciprocal to 0.9524. Changing 60° to 30° doubled the period. Seed 36 changed the sample plots while preserving the table and geometry. Dragging to 0.90 and setting 1 paused stationary views. Space on Reset restored seed 35, the opening table and identical canvas contents.

The automated Enter event did not activate Reset. Manual Enter verification remains open.

## Realization overlay

The bottom plot keeps all 500 observations from each realization in the current browser session. The upper New realization button and the ensemble controls append paths. Keep latest only discards older paths. Changing the roots or resetting starts a fresh comparison. The upper plot still shows the first 120 observations.

Numerical checks and JavaScript syntax checks passed. In Windows Chrome, three rapid clicks increased the count from one to four. Keep latest only returned it to one without changing the other plots. Verified radius 1.05, angle 30°, reseeding, dragging to 0.90, radius 1 and Space reset. The overlay cleared with the other stationary views and reset restored all five canvases. Stage 2 adds a retention limit.

## Ensemble Stage 1 · Reviewed

The ensemble defaults to ±4 theoretical standard deviations. Auto fits every retained observation. The selector affects only the bottom plot. R omits the unconditional variance and SD when the stationary simulation pauses.

- `Rscript tests/check.R` passed, including independent Yule–Walker solves, seed invariance and boundary cases. `node --check www/lab.js` passed.
- In headless Windows Chrome, the opening coefficients were (0.8, −0.64). All 50 additions stayed at ±5.96 displayed limits. Across seeds 35–85 the warning counted three observations outside the limits, matching R. Auto showed ±7. Switching back reproduced the same canvas with no additional model requests.
- Keep latest only, radius 1.05, angle 30°, reseeding, a drag to 0.90 and radius 1 behaved as expected. The SD cleared and the selector disabled when paused. Keyboard Reset restored seed 35 and all five opening canvases.

The existing temporary mismatch between drag previews and server results remains out of scope.

## Ensemble Stage 2 · Reviewed

The ensemble now offers +1, +10 and +50 with a count and latest seed. Each batch uses one request. While it runs, generation and Keep latest only are disabled. Batches must fit in the remaining capacity. Keep latest only frees space without reseeding. Stage 4 raised the original 200-path limit to 400.

- `Rscript tests/check.R` passed for ten paths versus single calls, latest diagnostics, a near-boundary batch of 50 and paused models. `node --check www/lab.js` passed.
- Headless Windows Chrome showed one model request and one overlay redraw for +10, with an immediate overlapping +50 blocked. Ten +1 clicks after reset reproduced all five canvas hashes. At 191 paths only single additions fit. At 200 all generation buttons were disabled. Auto and Theoretical preserved all paths. Keep latest only retained seed 234, then New realization advanced to 235.
- Tested radius 1.05, angle 30°, +50, dragging to 0.90, radius 1 and keyboard Reset. Pausing cleared the ensemble and disabled generation. Reset restored the opening canvases and seed 35.

The drag preview timing issue remains outside this increment.

## Ensemble Stage 3 · Reviewed

Five checkboxes double as a legend. Hide individual paths to compare the orange ensemble mean and sample SD band with the green theoretical references. The collapsible explanation covers convergence and lag covariance. With one path, the band is unavailable until another path arrives.

- `Rscript tests/check.R` passed. With Node and jsonlite available, it checked the browser function in `www/ensemble.js` against R column means and sample SDs for hand-built fixtures and ten simulated paths. Both browser scripts passed `node --check`.
- Headless Windows Chrome confirmed toggles preserved the ensemble without model requests. Adding a path changed empirical overlays while the theoretical-only canvas stayed identical. Keep latest only disabled the band. Adding another path restored it.
- Checked the opening coefficients, radius 1.05, angle 30°, +50, dragging to 0.90, radius 1 and keyboard Reset. Pausing disabled all layers. Reset reproduced all opening plots and seed 35.

The existing drag preview timing remains unchanged.

## Ensemble Stage 4 · Reviewed

Stage 4 initially supported 400 paths. A draggable cursor and keyboard slider select a time for the density histogram and empirical versus theoretical moments. The optional Gaussian curve starts enabled. The histogram retains its own ±4 SD range even in Auto. Its warning counts excluded values, which still contribute to the table.

- `Rscript tests/check.R` passed, including independent Gaussian density checks, histogram endpoints, outliers and density normalization. Both JavaScript files passed `node --check`.
- Windows Chrome reached 400 paths at seed 434 and disabled additions. At observation 250, the empirical mean −0.040, variance 2.099 and SD 1.449 matched an independent R calculation. Dragging to 500, pressing left to 499, selecting 464 and 1 and toggling the Gaussian kept the same axes and issued no new model requests. Time 464 flagged one out-of-range value.
- Verified Keep latest only, reseeding, radius 1.05, angle 30°, +50, dragging to 0.90 and radius 1. Paused views cleared. Keyboard Reset restored seed 35, observation 250 and the opening histogram and path canvases.

Browser checks used headless desktop Chrome. Touch interaction on physical devices remains unverified.

## Current ensemble limit

The browser now retains up to 500 paths. Windows Chrome reached 500 at seed 534 and blocked further additions. Cursor movement still updated the histogram. Keep latest only retained seed 534 and the next path used 535. Radius 1.05, dragging inside the circle, radius 1 and keyboard Reset passed. R numerical checks and both JavaScript syntax checks passed.

## Spectral density Stage 1 · Numerical implementation

[R/spectral.R](../R/spectral.R) provides independent linear-power estimators for a supplied series. Try `source("model.R")`, `x <- experiment(1.25, 60, 35)$trace`, then `raw_periodogram(x)`, `daniell_spectrum(x, 7)`, `parzen_spectrum(x, 50)` or `bartlett_spectrum(x, 50)`. The seven-bin estimate and dB scale remain the defaults.

- `Rscript tests/check.R` passed. Checks cover direct DFT, even and odd Parseval accounting, exact seven-bin compatibility, span one, window weights, direct lag sums, theoretical variance integration, dB conversion, negative power handling, unchanged RNG state and paused results.
- A separate Shiny session on port 3839 passed headless Windows Chrome regression checks for the opening coefficients, reseeding, ensemble additions, radius 1.05, angle 30°, dragging to 0.90, radius 1 and keyboard Reset. The original realization, ACF and spectrum canvases returned on reset.

## Spectral density Stage 2 · Reviewed

The Spectral Density panel now offers four estimators, remembered bandwidths, local scale and visibility switches, and contextual smoothing help. The peak checkbox uses an analytical peak calculated in R. The server reuses the current trace for spectral edits.

- `Rscript tests/check.R` passed, including estimator switching, unchanged seeds and sample ACF, an independently optimized interior peak and maxima at zero and Nyquist. Both JS files passed syntax checks.
- Headless Windows Chrome checked all four estimators with 11 retained paths. ArrowRight changed Daniell span 7 to 9. Switching methods restored span 9 and Parzen lag 200 after Bartlett lag 5. Trace, ACF, geometry, ensemble and histogram canvases stayed identical. Scale and layer switches triggered no model or estimator requests.
- Checked desktop and 375-pixel layouts for horizontal overflow, radius 1.05, angle 30°, +50, dragging inside, radius 1 and keyboard Reset. Reset restored the opening canvases and controls. Local R timing averaged about 0.2–1.1 ms per estimate across 100 calls per method at maximum settings, excluding transport and rendering.

Touch hardware remains untested.

## Spectral density Stage 3 · Reviewed

The spectrum has a scale-aware vertical label and a four-entry legend. The comparison table shows the system frequency, analytical peak and strongest estimated bin with their periods. The estimated row includes the active method and bandwidth. Close markers can overlap at plot resolution, so compare their numerical values in the table.

- `Rscript tests/check.R` passed for all four estimators, periods and boundary maxima. Both browser scripts passed syntax checks.
- Headless Windows Chrome showed opening frequencies 0.1667 (system), 0.1644 (theoretical peak) and 0.1660 (seven-bin Daniell, seed 35). At radius 1.80, angles 15° and 165° gave zero with no finite period and 0.5 with period 2.00 respectively.
- Verified all estimators, keyboard bandwidth edits, scales, layer controls, desktop and 375-pixel widths, radius 1.05, reseeding, drag inside, radius 1 and keyboard Reset. The summary hid while paused and returned to opening values on reset.

## Spectral density Stage 4 · Reviewed

Understanding Spectral Density opens below the controls. Six short explanations cover variance and linear spectral area, noisy periodograms, smoothing bias and variance, window types, root frequency versus peak, and the dB transformation.

The R suite passed. In headless Windows Chrome, Space opened and closed the guide without changing the seed or six canvases or sending model or estimator requests. The open guide fit a 375-pixel viewport without horizontal overflow. Verified radius 1.05, angle 30°, +50, dragging inside the circle, radius 1 and keyboard Reset. Reset restored the opening plots and preserved the open guide.

Physical touch and screen reader behavior remain unverified.

The revised guide starts with a six-observation cycle, explains what to look for in each curve and puts the equation under Show the math behind the graph. Three optional links lead to an interactive introduction, sample plots and an R lesson. Verified the destinations, three new-tab links, keyboard operation of both disclosures and the expanded layout at 375 pixels in Chrome. The seed and six plots stayed unchanged when opening both disclosures.

## Spectral density Stage 5 · Reviewed

Open Try these experiments below the spectral guide. Five starting points pair a short question with controls for new samples, smoothing, Parzen versus Bartlett, marker separation and display scale. Selecting a starting point retains the seed. A root change starts a fresh ensemble. Reset clears the selection.

Headless Windows Chrome verified all five presets. The raw shortcut respected the 500-path cap. All six Daniell spans preserved the 11-path ensemble and trace. Switching lag windows at M = 50 and switching scales reused the same sample. The marker exercise moved from 1.05 to 1.80 at 30°. Checked keyboard activation, the 375-pixel layout, dragging inside, radius 1 and keyboard Reset. The R suite and JS syntax checks passed. Physical touch and screen readers remain untested.

## Mean ergodicity Stage 1 · Reviewed

The [accepted design](decisions/004-ergodicity.md) and [roadmap](roadmap.md) record seven stages. Path selection is available in the existing ensemble graph. Hover to preview, click to pin or choose a number. Previous, Next and Random select retained paths. Follow latest tracks new additions. Selected only changes the display while the histogram and ensemble statistics still include every path. Upper diagnostics continue to use the latest seed.

- `Rscript tests/check.R`, `node tests/selection.js` and JavaScript syntax checks passed. Selection tests cover crossings, endpoints, misses and clipped segments.
- In headless Windows Chrome with 500 paths, path 137 selected seed 171. Hover preview and click agreed on path 261, seed 295. Dragging the observation line to 500 and using the keyboard to reach 499 preserved the pin. Verified navigation, random selection, following the latest, isolation, clearing, pinning across a batch, keyboard number selection and a 375-pixel layout. Selection edits left the trace and histogram unchanged and sent no model requests.
- Verified opening settings, radius 1.05, angle 30°, reseeding, dragging inside, radius 1 and keyboard Reset to seed 35. Dense crossings can be ambiguous, so use the numeric control for exact selection. Physical touch remains unverified.

## Mean ergodicity Stage 2 · Reviewed

The Ergodicity tab adds a synchronized graph of the selected running mean and the ensemble mean. The table compares time statistics with the cross-section at the cursor and the theoretical marginal moments. Cumulative and Full realization change only the selected path column. Reset opens Ensemble at observation 250.

- The R suite compared all 500 prefixes against R mean, variance and SD. Node selection tests and browser script syntax checks passed.
- In headless Windows Chrome with 11 paths and seed 37 pinned, the table at observation 250 matched independent R calculations in both modes. Verified undefined variance and SD for one value, keyboard tabs, shared cursor dragging to 500, a retained pin across reseeding, Keep latest only, 375-pixel layout, radius 1.05, angle 30°, +50, dragging inside, radius 1 and keyboard Reset. Switching tabs or modes sent no simulation requests.
- Physical touch and screen reader testing remain outstanding.

## Mean ergodicity Stage 3 · Reviewed

The process selector changes the lower workspace between stationary AR(2) and a paired random walk. Both tabs use the chosen process. Theory in the table refers to the marginal distribution at the cursor. The Ergodicity tab reports the variance of the walk’s running mean separately. Both lower views pause when the AR(2) simulation pauses. The fixed walk scale uses ±4√500, so very early distributions occupy a narrow part of the histogram.

- R checks confirmed exact compatibility with the previous seeded filter, paired walk increments, single versus batch output, Gaussian scaling and running mean variance against a direct covariance matrix.
- In Windows Chrome, the 11-walk ensemble matched R at observations 1, 250 and 500. Switching processes and tabs preserved the pinned seed, observation, upper plots and model request count. Switching back reproduced the AR(2) canvases. Tested +50, Keep latest only, a 375-pixel viewport, radius 1.05, angle 30°, a drag to 0.90, radius 1 and keyboard Reset.

## Mean ergodicity Stage 4 · Reviewed

The tabs now sit above the path plot. Process comparison stacks paired AR(2) and random walk paths with shared hover, pin, observation cursor and layer controls. Independent limits are the default. Shared uses the wider of the two ranges. Single-process tabs retain their previous process choice.

- R numerical checks, Node selection and scale tests, and browser script syntax checks passed.
- Headless Windows Chrome verified keyboard tab selection, both scale modes, layer changes, paired preview and pin from the walk plot, synchronized cursor endpoints, a pin across reseeding, Keep latest only, 375-pixel layout, radius 1.05, angle 30°, +50, dragging inside, radius 1 and keyboard Reset. Opening theoretical limits were ±5.96 and ±89.44. Auto at radius 1.01, angle 15° and seed 35 gave ±45 and ±27. Shared used ±45 for both and switching back restored the walk view.

### Blank realization plot investigation

Simulating an older ensemble script without the new scale helper stopped drawing while the HTML cursor remained visible. Fresh Windows Chrome loaded correctly, so the cause in the original browser is unconfirmed. Local CSS and script URLs now include content fingerprints. If all available layers are off, Show realizations restores paths without a new simulation.

Verified actual canvas pixels and no JavaScript errors on load and reload, all three tabs, +10, hide and restore, radius 1.05, angle 30°, reseeding, dragging inside, radius 1 and keyboard Reset. The user confirmed the plots returned after closing and reopening the tab.

## Mean ergodicity Stage 5 · Reviewed

Process comparison links two fixed-axis histograms, a moments table and a variance plot to the same observation. Sample and theoretical variance curves can be toggled independently on linear or logarithmic axes. The table includes out-of-range observations. One pair gives sample means only.

- R and JavaScript tests covered sample variance, one-pair behavior and variance scales. JavaScript syntax checks passed.
- Windows Chrome matched independent R moments for seeds 35–45 at observations 1, 250 and 500. Moving the cursor, changing tabs, toggling Gaussian overlays and changing variance display options made no simulation requests. The 500-pair check flagged one AR(2) value outside the histogram at observation 464.
- Checked Keep latest only, a 375-pixel viewport, radius 1.05, angle 30°, +50, dragging inside the circle, radius 1 and keyboard Reset. Physical touch and screen readers remain untested.

## Mean ergodicity Stage 6 · Reviewed

Ensemble and Ergodicity offer Random level + noise. Each seed gives one standard normal level and 500 independent standard normal shocks shared with the AR(2) and walk. The selected level appears numerically and as a dotted line on the running mean graph. Process comparison retains its AR(2) and walk plots.

- R and Node checks passed, including seeded batch equivalence, unchanged AR(2) and walk paths, Gaussian density, running mean variance against a covariance matrix and browser sample statistics.
- Windows Chrome matched independent R values for 11 paths at observations 1, 250 and 500. Seed 37 retained its level −0.462 and 500-observation mean −0.386 through tab changes and growth to 500 paths. Switching processes preserved upper plots without simulation requests.
- Checked Keep latest only, 375-pixel layout, radius 1.05, angle 30°, +50, dragging inside the circle, radius 1 and keyboard Reset. Reset restored seed 35 and the original canvases. Physical touch and screen readers remain untested.

Theoretical ±1 SD now uses bright yellow dashes with dark edges and a matching legend. Windows Chrome verified the bounds on all three models with 500 paths, including toggling both comparison plots off and on. R and Node checks passed.

## Mean ergodicity Stage 7 · Reviewed

Try these ensemble experiments offers four questions with live readings, observation shortcuts and optional answers. Understanding stationarity and ergodicity explains how to read along one path and across paths. Presets change display settings locally. Learners choose when to add paths.

- R and Node checks passed, including all 500 prefixes for the AR(2) and random-level paths. All browser scripts passed syntax checks.
- Windows Chrome verified all four experiments at desktop and 375-pixel widths. Live values matched R at the observation shortcuts. Choosing lessons preserved pinned seed 37 and sent no model requests. Enter and Space activated the first experiment. The Enter simulation required including the carriage return in the browser event.
- Checked +10, +50, path navigation, answer reveal, Keep latest only, radius 1.05, angle 30°, a drag inside the circle, radius 1 and keyboard Reset to seed 35. Physical touch and screen readers remain untested.

All seven stages have been approved. Collect feedback before expanding the lesson.
