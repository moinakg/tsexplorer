# Time Series Explorer

First local iteration • AR(2) Root Geometry Explorer

In Ubuntu under WSL2, install R and Shiny once with the distribution packages.

    sudo apt update
    sudo apt install r-base r-cran-shiny

Run from the directory containing app.R.

    Rscript tests/check.R
    bash run.sh

Open http://localhost:3838 in Windows. Stop the server with Ctrl+C. Restart after editing source files. If another process already uses 3838, run with a different port via the following command and open the matching URL.

    Rscript -e 'shiny::runApp(".", host="127.0.0.1", port=3839)'

## First experiment

Choose **Try radius 1.05** at 60°. Look at the ACF decay and spectral concentration. Change the angle to 30° and look for the longer cycle. Choose **New realization** to vary only the innovations. Reset restores radius 1.25, angle 60° and seed 35.

## Implementation

- app.R connects Shiny input and output. model.R computes all statistics with base R and stats.
- www/lab.js handles dragging, sliders and drawing. www/lab.css controls layout.
- tests/check.R checks reproducibility, coefficients, seed effects and stationarity boundaries.
- The roots belong to the lag polynomial. Radius at or below one pauses the causal stationary simulation. Radius is rounded to hundredths and angles to degrees.
- All 500 retained observations contribute to the sample diagnostics after 1,500 burn-in steps. The spectrum shows the positive half of a two-sided density on a 10 log10 scale. The sample estimate averages up to seven neighboring periodogram bins, excluding DC. The dashed line marks the root frequency.
- This local build uses system packages. No hosted services or credentials are required.

## Project documents

- [Development status and next steps](docs/development-status.md)
- [Roadmap](docs/roadmap.md)
- [Decision records](docs/decisions/README.md)
- [MVP feature set](docs/product/mvp-feature-set.md)
- [High-level design and module map](docs/architecture/high-level-design.md)
- [Infrastructure decisions](docs/architecture/infrastructure.md)
- [Working with Codex](AGENTS.md)

## License

Copyright 2026 Moinak Ghosh. Licensed under the [Apache License, Version 2.0](LICENSE).
