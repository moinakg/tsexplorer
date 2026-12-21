# Development status

**2026-12-20 · Local AR(2) prototype · [Source baseline](https://github.com/moinakg/tsexplorer/commit/213b351decfc0cfb8f01efbbed3a8b92a46678d8)**

## Current implementation

The prototype links a conjugate root pair, simulated realization, ACF and spectrum. Start in [app.R](../app.R) for Shiny coordination, [model.R](../model.R) for calculations and [lab.js](../www/lab.js) for interaction. The real-data lesson, recipe exchange and hosted deployment are planned.

## Local verification and next step

The explorer now explains the unit circle and conjugate radii. Its table retains both lag roots, reciprocal magnitudes and signed frequencies even when stationary plots pause.

On WSL2 with R 4.5.2 and Shiny 1.10.0, `Rscript tests/check.R` passed, including seed invariance of theory. The sandbox blocked socket creation. Running `bash run.sh` outside it on loopback returned HTTP 200 and headless Windows Chrome connected to http://127.0.0.1:3838/.

Chrome drew all four plots at coefficients (0.8, −0.64). Radius 1.05 raised the reciprocal to 0.9524. Changing 60° to 30° doubled the period. Seed 36 changed the sample plots while preserving the table and geometry. Dragging to 0.90 and setting 1 paused stationary views. Space on Reset restored seed 35, the opening table and identical canvas contents.

The automated Enter event did not activate Reset. Check Enter manually in a visible browser next, then add exact numeric radius and angle fields alongside the sliders.

## Realization overlay

The bottom plot keeps all 500 observations from each realization in the current browser session. Both New realization buttons append paths. Keep latest only discards older paths. Changing the roots or resetting starts a fresh comparison. The upper plot still shows the first 120 observations.

Numerical checks and JavaScript syntax checks passed. In Windows Chrome, three rapid clicks increased the count from one to four. Keep latest only returned it to one without changing the other plots. Verified radius 1.05, angle 30°, reseeding, dragging to 0.90, radius 1 and Space reset. The overlay cleared with the other stationary views and reset restored all five canvases. History has no fixed cap, so long sessions may slow down. A follow-up check could measure redraw time with hundreds of paths.
