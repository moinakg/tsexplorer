# 001 · Use R Shiny for the MVP

**Accepted**

A learner should be able to change one root parameter and understand its effect on the realization, autocorrelation and spectrum. Building one complete experiment lets us evaluate that interaction before generalizing the application.

Use R Shiny with ordinary R functions for statistics. R provides simulation and diagnostics in the same language as the teaching examples. Keep drag feedback in the browser and use Shiny for session coordination. A separate Python service would introduce another runtime and a second interface to test.

The tradeoff is that a long fit can delay other sessions in the same R process. Bound the work, trigger fits explicitly and measure latency before adding workers. Revisit the runtime if profiling reveals a specific bottleneck.

See the [module map](../architecture/high-level-design.md) and [release scope](../product/mvp-feature-set.md).
