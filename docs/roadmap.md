# Roadmap

Work in small runnable increments. The [development status](development-status.md) tracks the current step. The [MVP feature set](product/mvp-feature-set.md) defines the detailed acceptance criteria.

## 1. Demonstrate the root lesson in WSL2

Verify the AR(2) prototype in a Windows browser. Hold the innovations fixed while moving a conjugate pair. Compare the decay of the ACF and the concentration of the spectrum as the radius approaches one. Change the angle and observe the cycle length. Check that a new realization changes the sample while preserving theory.

**Done when** a learner can repeat the experiment, cross the stationarity boundary without stale results and reset using keyboard controls.

## 2. Build one real-data lesson

Choose one redistributable, versioned series and document its units and sampling interval. Add a visible training cutoff, then AR(1) and AR(2) fits, residual diagnostics and forecasts with 95% prediction intervals. Compare holdout RMSE against a last-observation forecast.

**Done when** changing withheld values changes scores while training diagnostics, fitted coefficients, forecasts and intervals stay fixed.

## 3. Prepare the first public release

Add a guided question per workflow and versioned JSON recipes. Test round trips in fresh sessions, keyboard access and isolation across browsers. Pin dependencies, build the Docker image and run numerical checks in CI. After deployment is requested, test the same image on the target host.

**Done when** both lessons are reproducible and the [infrastructure acceptance checks](architecture/infrastructure.md) have measured results, including the proposed 20-session test.

## Later

Consider editable real roots, higher-order ARMA, seasonal models, rolling evaluation and engineering case studies after feedback on the two lessons. Keep uploads and persistent accounts out of the first release.
