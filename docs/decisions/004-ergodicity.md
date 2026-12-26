# 004 · Compare time and ensemble averages

**Design accepted December 25, 2026.** The [development status](../development-status.md) records which stages have shipped locally.

A student should be able to follow one path across time and compare it with the values of many paths at one time. Keep the upper root, realization, ACF and spectral panels focused on the latest stationary AR(2) realization. The lower workspace will use Ensemble, Ergodicity and Process comparison tabs sharing a disposable session, 500 observations per path, up to 500 paths, one selected path and one observation cursor. Switching views must preserve the data.

## Interaction

Follow the latest path until the learner pins a path by clicking or selecting its number. Offer hover preview, previous, next, random and a way to show the selected path alone. Keep the vertical cursor draggable independently. Display the selected seed because path numbers are relative to the retained ensemble.

Use a separate synchronized graph for the running mean of the selected path through time t and the mean of all M paths at time t. Small fluctuations in averages should be visible even when individual paths have a large spread. Show the two sample sizes and the theoretical mean. Increasing M and increasing t answer different questions. A finite simulation illustrates convergence, but cannot prove it.

## Process choices

| Model | Marginal variance at t | Weakly stationary | Time average converges to the process mean |
| --- | --- | --- | --- |
| Existing causal Gaussian AR(2) | Constant γ(0) | Yes | Yes |
| Zero-drift random walk starting at zero | t | No | No |
| Random level plus white noise | Var(Z) + Var(ε) | Yes | No |

All three have theoretical mean zero. For each seed, preserve the AR(2) burn-in of 1,500 and use the same 500 retained unit-variance Gaussian shocks for the paired random walk. Draw independent streams across realizations. Paired processes share shocks, so their paths are dependent within a pair. The walk starts at zero immediately before the first retained shock. Its SD bounds are ±√t and its running mean has variance (t+1)(2t+1)/(6t). Keep stationary AR(2) formulas out of the walk view.

For the stationary counterexample, draw an independent zero-mean Gaussian level Z once per path and hold it fixed. Add independent zero-mean Gaussian white noise at each observation. The time average tends to the path's own Z while the ensemble mean at fixed t tends to zero. This example separates stationarity from mean ergodicity.

## Comparison and delivery

Stack synchronized process plots with independent theoretical limits by default and an option for shared limits. The walk uses ±4√500 across the full time span. Keep histogram bins and limits stable as the cursor moves. Compare empirical and theoretical marginal distributions, statistics and variance versus time. Use the [roadmap](../roadmap.md) for implementation order. Longer paths and time averages of other statistics can follow learner review.
