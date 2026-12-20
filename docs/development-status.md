# Development status

**2026-12-20 · Local AR(2) prototype · [Source baseline](https://github.com/moinakg/tsexplorer/commit/213b351decfc0cfb8f01efbbed3a8b92a46678d8)**

## Current implementation

The prototype links a conjugate root pair, simulated realization, ACF and spectrum. Start in [app.R](../app.R) for Shiny coordination, [model.R](../model.R) for calculations and [lab.js](../www/lab.js) for interaction. The real-data lesson, recipe exchange and hosted deployment are planned.

## Next session in WSL2

The project browser previously failed to load localhost on port 3838. The cause is unresolved. This does not establish a failure on the user's WSL2 machine. No WSL2 browser pass has been recorded.

1. Follow the [Ubuntu setup](../README.md). From the repository root run `Rscript tests/check.R`, then `bash run.sh`. Keep the terminal open and capture any startup error.
2. In a second Ubuntu terminal run `curl -sS -o /dev/null -w '%{http_code}\n' http://127.0.0.1:3838/`. If it fails, check the server log and `ss -ltnp | grep 3838`. If Ubuntu responds, open the same URL in Windows.
3. Confirm all four plots render and respond. A successful HTTP request alone only checks the initial page. If controls stall, inspect browser console errors, the WebSocket connection and R output.
4. Check the opening coefficients (0.8, −0.64). Try radius 1.05, change the angle from 60° to 30°, then request a new realization. Verify theory stays fixed on reseeding. Cross the unit circle and check that invalid stationary results clear. Reset to radius 1.25, angle 60° and seed 35.

Record the environment, checks run and first failing step here. Once the lesson works locally, use the [roadmap](roadmap.md) to choose the next increment.
