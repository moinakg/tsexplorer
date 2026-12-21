# Development status

**2026-12-21 · Local AR(2) prototype · [Source baseline](https://github.com/moinakg/tsexplorer/commit/51f0623)**

## Current implementation

The prototype links a conjugate root pair, simulated realization, ACF and spectrum. Start in [app.R](../app.R) for Shiny coordination, [model.R](../model.R) for calculations and [lab.js](../www/lab.js) for interaction. The real-data lesson, recipe exchange and hosted deployment are planned.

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

## Spectral density Stage 5 · Ready for review

Open Try these experiments below the spectral guide. Five starting points pair a short question with controls for new samples, smoothing, Parzen versus Bartlett, marker separation and display scale. Selecting a starting point retains the seed. A root change starts a fresh ensemble. Reset clears the selection.

Headless Windows Chrome verified all five presets. The raw shortcut respected the 500-path cap. All six Daniell spans preserved the 11-path ensemble and trace. Switching lag windows at M = 50 and switching scales reused the same sample. The marker exercise moved from 1.05 to 1.80 at 30°. Checked keyboard activation, the 375-pixel layout, dragging inside, radius 1 and keyboard Reset. The R suite and JS syntax checks passed. Physical touch and screen readers remain untested.

Next step is learner review of the guided exercises.
