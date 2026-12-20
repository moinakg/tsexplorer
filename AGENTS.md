# Time Series Explorer

Build an interactive, open-source time-series teaching tool in R Shiny. Work in small, runnable increments. Start from the current learner workflow and keep each change easy to try locally.

## Local development

- Run from the repository root in Ubuntu under WSL2. See README.md for package installation. The current prototype uses system R, stats and Shiny.
- Run `Rscript tests/check.R` for numerical checks and `bash run.sh` to serve on 127.0.0.1:3838. Keep the server running during browser checks. Confirm the page connects and draws the plots. An HTTP response alone does not verify a Shiny session.
- For a startup problem, inspect the terminal output, R and Shiny versions, and the port listener inside Ubuntu before changing networking. Test with `curl -sS -o /dev/null -w '%{http_code}' http://127.0.0.1:3838/` inside WSL and open the same address in Windows.
- Keep development local until deployment is explicitly requested. Docker, renv, CI and DigitalOcean are future work. Keep secrets, private datasets and local R state out of Git.

## Code and statistical conventions

- Keep statistics in ordinary R functions in model.R, session coordination in app.R, and browser interactions and styling in www/. Keep user state session-local and disposable.
- Plot lag-polynomial roots. For a conjugate pair, use phi1 = 2 cos(theta) / r and phi2 = -1 / r^2 with theta in radians. The stationary causal simulation requires r > 1. Preserve conjugacy and clear invalid results at the boundary.
- Hold innovations fixed when editing coefficients. A new seed changes sample results while preserving theory. Keep sample and theoretical outputs distinguishable, including the distinction between root frequency and spectral peak.
- When editing the explorer, check the opening coefficients (0.8, -0.64), try radius 1.05, change the seed, drag through the unit circle and reset. Verify the linked plots update together. Report which checks ran.
- For future real-data fitting, fit on the training prefix only and keep the holdout separate. Use redistributable data with provenance.

## Planning references

Read docs/product/mvp-feature-set.md for intended scope and docs/architecture/high-level-design.md for module boundaries. Consult docs/architecture/infrastructure.md for hosting and recovery decisions. These documents include planned features. Check the current implementation before describing a feature as available.

Start a new session with [development status](docs/development-status.md). Check the [roadmap](docs/roadmap.md) for sequencing and the [decision records](docs/decisions/README.md) for rationale. When an increment changes the handoff, update the status with what works, checks actually run, unresolved issues and the next small step. Keep proposed work separate from verified behavior.
