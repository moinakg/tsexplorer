# Roadmap

Work in small runnable increments. The [development status](development-status.md) tracks the current step. The [MVP feature set](product/mvp-feature-set.md) defines the detailed acceptance criteria.

## 1. Demonstrate the root lesson in WSL2

Verify the AR(2) prototype in a Windows browser. Hold the innovations fixed while moving a conjugate pair. Compare the decay of the ACF and the concentration of the spectrum as the radius approaches one. Change the angle and observe the cycle length. Check that a new realization changes the sample while preserving theory.

**Done when** a learner can repeat the experiment, cross the stationarity boundary without stale results and reset using keyboard controls.

## 2. Extend the ensemble lesson

Follow the [accepted design](decisions/004-ergodicity.md) in independently reviewable stages. See [development status](development-status.md) for checks completed.

1. Select a realization by hover and click or by number. Preserve its seed across additions.
2. Add the tabbed workspace and compare the selected running mean with the ensemble mean on a synchronized graph.
3. Simulate a zero-drift random walk with the same shocks and calculate its theoretical moments.
4. Compare synchronized AR(2) and random walk ensembles with independent or shared scales.
5. Link marginal histograms and compare variance over time.
6. Add the stationary random-level example to show why stationarity alone does not ensure mean ergodicity.
7. Add student-friendly explanations and guided experiments.

## 3. Build one real-data lesson

Choose one redistributable, versioned series and document its units and sampling interval. Add a visible training cutoff, then AR(1) and AR(2) fits, residual diagnostics and forecasts with 95% prediction intervals. Compare holdout RMSE against a last-observation forecast.

**Done when** changing withheld values changes scores while training diagnostics, fitted coefficients, forecasts and intervals stay fixed.

## 4. Prepare the first public release

Add a guided question per workflow and versioned JSON recipes. Test round trips in fresh sessions, keyboard access and isolation across browsers. Pin dependencies, build the Docker image and run numerical checks in CI. After deployment is requested, test the same image on the target host.

**Done when** both lessons are reproducible and the [infrastructure acceptance checks](architecture/infrastructure.md) have measured results, including the proposed 20-session test.

## Later

Consider editable real roots, higher-order ARMA, seasonal models, rolling evaluation and engineering case studies after feedback on the two lessons. Keep uploads and persistent accounts out of the first release.
