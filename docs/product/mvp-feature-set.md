# Time Series Explorer | MVP feature set

Draft for review • December 18, 2026 • Intended path `docs/product/mvp-feature-set.md`

**Build the Root Geometry Explorer first. Ship v0.1 when a learner can also take one real series from inspection to a scored forecast.** The two workflows teach complementary skills. In the explorer the learner knows the generating process and can study sampling variability. With observations alone the learner has to propose a model and test how well it predicts.

The scope below assumes R Shiny, one experiment per browser session and a disposable host. The product implements the boundaries in the [high-level design](../architecture/high-level-design.md) and uses the deployment checks in the [infrastructure decision](../architecture/infrastructure.md).

## 1. Explore a model | Root Geometry Explorer

**Opening experiment.** Show the equation, unit circle, both lag-polynomial roots and a simulated series on first load. Start with a zero-mean AR(2), root modulus 1.25 and angle 60°. Ask the learner to predict what will happen to the oscillations if they keep the angle fixed and bring the roots closer to the circle. Let them make that change, compare the plots, then generate another realization of the same model.

| First-release feature | Observable behavior |
|---|---|
| Linked root and equation controls | Drag one root and its conjugate follows. Numeric modulus and angle fields support exact values and keyboard operation. A coefficient pair can also be entered. Keep the last valid model when the pair falls outside the supported complex-conjugate family and explain how to return to it. |
| Root interpretation | Use roots of the lag polynomial 1 − φ₁z − φ₂z². Display modulus, angle, and root frequency in cycles per observation. At the opening settings the recursion coefficients are φ₁ = 0.8 and φ₂ = −0.64. Label the circle and show the causal stationarity status in text. |
| Controlled simulation | Start with 500 observations and Gaussian innovations of unit variance. Offer a bounded sample-size control, visible seed, New realization and Reset. At fixed seed and length reuse the same innovations and initialization policy across model edits. |
| Linked time, lag and frequency views | Show the realization, sample and theoretical ACF, and the sample spectral estimate alongside the theoretical spectrum. Use matching frequency units and normalization. Label each curve and let the learner distinguish the root frequency from the spectrum’s maximum. |
| Boundary exploration | Preview movement during a drag and refresh the numerical results on release. At or within the documented tolerance of the unit circle, or inside it, retain the geometry and equation, explain the status, and clear the stationary simulation and theoretical outputs. Returning outside restores the valid views. |

**Acceptance demonstration.** Change the radius from 1.25 to 1.05 at 60°. The decay factor per lag increases from 0.8 to about 0.952, while the root frequency stays at 1/6 cycle per observation. The learner can see this relationship in the theoretical curves even if it is hard to see in one short sample. Changing only the seed then changes the realization and empirical diagnostics while preserving the equation and theoretical curves.

## 2. Explore real data | Inspect, fit and forecast

**Opening experiment.** Can a low-order autoregression beat the simple forecast that the next observation equals the last one? Bundle one versioned, regularly sampled, univariate series with a clear redistribution basis. A short CPU-utilization trace from a controlled Linux workload is the preferred candidate if a suitable trace is ready. Include sampling interval, units, sample count, collection context and source. Dataset selection remains open. Choose a series that can be taught meaningfully on its original scale.

| First-release feature | Observable behavior |
|---|---|
| Inspect and set the split | Plot the observations against their time index. Default to a final contiguous holdout of 10 observations for a suitably long example. Let the learner change its length within documented bounds. During model choice, show the training prefix, its sample ACF/PACF and a marker at the forecast origin. Reveal the holdout on evaluation. |
| Make a model choice | Offer AR(1) and AR(2) with an estimated mean and one documented estimator. Fit on an explicit action. Show the fitted equation, the mean convention, training sample size and fitted roots. Fitted real roots can appear in the read-only result even though the interactive editor initially handles a complex pair. |
| Check residuals | Show the training residual time plot and ACF. Prompt the learner to inspect remaining lag structure and retry the other candidate. On a fit failure show the reason and clear the affected forecast. Mark results stale when the order or split changes. |
| Forecast and score | Plot forecasts from the cutoff through the holdout with 95% model-based prediction intervals. Overlay the observed holdout and last-observation forecast. Show both RMSEs in the original units using the identical horizon and timestamps. Either model can lose to the benchmark. |

**Acceptance demonstration.** Modify only the withheld values in a test fixture. Training diagnostics, fitted coefficients, forecasts and intervals stay identical. The holdout scores respond to the changed observations. Switching from AR(1) to AR(2) leaves the observed series and split intact. Explain that repeated candidate selection after revealing the holdout is exploratory and changes how its score should be interpreted.

## 3. Ship both workflows together

- **One guided example per workflow.** Each opens a working preset, poses one prediction question and gives the learner a concrete change to try. Free exploration uses the same controls.
- **Export, import and reset.** Download a small, versioned JSON experiment recipe containing the model settings and seed or dataset ID, version, candidate and split. Include the app version. On import, validate the fields, explain unsupported versions and regenerate the results. A fresh session can reproduce an exported experiment on the same release. Users can reset to either opening preset.
- **Release checks.** Verify the AR(2) fixture, boundary handling, seed invariance for theory, and holdout isolation. Complete both workflows with keyboard controls. Open two browsers and verify independent experiment state. Run the planned 20-session test with a simultaneous fit and root edit, targeting p95 ordinary updates under 500 ms on the selected host. Measure fit latency separately. These are proposed acceptance tests.
- **Delivery order.** First demonstrate the root lesson locally. Next demonstrate a complete real-data lesson on the bundled series. Then validate export/import, accessibility, session isolation and load on the deployed image before the public release.

## 4. What can wait

| Deferred feature | Reason to defer / when to revisit |
|---|---|
| Editable real-root factors, arbitrary-order ARMA, MA invertibility and interactive unit-root simulations | Each introduces a distinct lesson and adds geometry or simulation rules. Expand after the AR(2) lesson is usable. |
| Differencing, seasonal ARIMA, VAR, estimator comparisons and automated order search | The initial forecasting question can be answered with two candidates. Add transformations with a lesson that needs them, including forecasts and intervals on the original scale. |
| Rolling-origin evaluation and multi-model leaderboards | A single visible split makes forecast timing easy to understand. Add repeated origins when teaching variability of forecast performance. |
| CSV uploads, live feeds, saved accounts and a dataset marketplace | A bundled, versioned series gives every learner the same reproducible exercise and keeps storage disposable. |
| Full Linux performance and acoustic measurement case studies | A single telemetry series may ship in v0.1. Multi-node attribution, impulse responses and decay analysis need dedicated learning objectives and data interpretation. |
| 3D root surfaces, continuous server-side recomputation during drags and shareable hosted workspaces | The linked 2D plots, numeric controls and downloadable recipe cover the first two experiments. Revisit richer interactions after observing where learners get stuck. |
