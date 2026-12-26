# Time Series Explorer

An open-source R Shiny teaching tool for exploring how a model shapes the patterns in a time series. In **Stochastic Process Explorer**, move a pair of AR(2) roots in **Root Geometry**, compare a simulated sample with theory, then generate hundreds of paths to see how much varies by chance.

## Run locally

In Ubuntu under WSL2, install system R and Shiny once.

```bash
sudo apt update
sudo apt install r-base r-cran-shiny
```

From the repository root, run the numerical checks and start Shiny.

```bash
Rscript tests/check.R
bash run.sh
```

Open [http://127.0.0.1:3838](http://127.0.0.1:3838) in Windows. Keep the terminal open. Confirm that the plots appear and respond to **Try radius 1.05**. Stop with Ctrl+C and restart after editing R source files. If port 3838 is busy, run the following command and open [port 3839](http://127.0.0.1:3839).

```bash
Rscript -e 'shiny::runApp(".", host="127.0.0.1", port=3839)'
```

No credentials or hosted services are needed. Each browser session has its own disposable experiment. Reloading starts over.

## Seven things to try

For a guided introduction to the lower plots, open **Try these ensemble experiments** above the tabs. Choose **More paths**, **Two averages**, **Growing spread** or **A lasting level**. Use the observation buttons to compare live readings, then open **Check your reasoning**. Choosing a lesson keeps your paths, roots, seed and pinned realization. Use the batch buttons to add paths.

### 1. Change the rhythm

**Reset** starts at radius 1.25, angle 60° and seed 35, with coefficients 0.8 and −0.64. Drag either root or use the sliders. The table shows both conjugate roots, their radius, signed angles, absolute reciprocals and signed frequencies.

Choose **Try radius 1.05**. Look for slower decay in the theoretical autocorrelation and a narrower spectral peak. Change the angle to 30° to double the system period from 6 to 12 observations. Root edits reuse the same random shocks. **New realization** changes the seed while keeping the model fixed.

### 2. Compare spectral estimates on one sample

In **Spectral Density**, compare the raw periodogram with Daniell, Parzen and Bartlett estimates. Each window remembers its own setting. A wider Daniell span smooths more. A larger maximum lag generally smooths less. Switch between linear and dB scales, and turn on the theoretical peak to compare it with the system frequency. The table reports both frequencies and the strongest estimated bin.

Open **Understanding Spectral Density** for a student guide and optional math, or **Try these experiments** for five presets. Estimator and scale changes preserve the sample and ensemble. A preset that changes the roots starts a new ensemble.

### 3. Follow one path through an ensemble

Use **+1**, **+10** or **+50** to add independent realizations, up to 500. Each path has 500 observations. The default scale stays at ±4 theoretical standard deviations. **Auto** shows all retained values. **Keep latest only** discards older paths.

- Hover over a path for a preview. Click to pin it, enter its number, or use **Previous**, **Next** or **Random**. The selected seed stays pinned across additions. **Follow latest** resumes tracking new samples.
- **Selected only** isolates the dark blue path. The upper plots still show the latest sample. The histogram, ensemble mean and sample SD band still use every retained path.
- Compare the ensemble mean and band with the theoretical mean and bounds. The sample SD needs at least two paths.
- Drag the vertical line or use the observation slider to inspect the distribution across paths at a single time. The histogram uses fixed bins, optional Gaussian density and individual marks for small ensembles. The table includes values outside the displayed range.

### 4. Compare time and ensemble averages

Choose **+10**, pin a realization, then open **Ergodicity** above the path plot. The purple line averages one path from its start through each observation. The orange line averages all retained paths at each time. The dashed green line marks the model mean of zero.

Move the observation slider or drag either vertical line. Below the graph, compare the mean, sample variance and standard deviation of your path with the ensemble and model values. **Cumulative** uses observations 1 through the cursor. **Full realization** uses all 500 observations for the path column only. The ensemble column always uses the cursor time. A dash marks unavailable values, including sample variance and SD with only one observation or path.

Switch back to **Ensemble** for the histogram. Both tabs share the path selection, cursor and data.

### 5. Follow the same shocks through a random walk

Choose **+50**, turn on **Theoretical ±1 SD**, then switch **Process** from Stationary AR(2) to Random walk. Each walk starts at zero and adds the same 500 random shocks used by its paired AR(2) realization. The upper plots always show AR(2). Switching the lower view keeps the paths, selected seed, cursor and tab.

Move the cursor from observation 1 to 500. The walk has mean zero at every time, but its variance grows from 1 to 500. Its theoretical SD bounds widen as ±√t. The fixed plot and histogram limits use four SDs at observation 500. Look under **Ergodicity** to see how earlier shocks persist in one walk’s running mean.

Root changes restart the paired ensemble. All lower views pause at or inside the unit circle because the paired AR(2) simulation requires stationary roots. The random walk is nonstationary by design.

### 6. Compare both processes together

Open **Process comparison** and select **Theoretical ±1 SD**. Compare the horizontal bounds in the AR(2) plot with the widening bounds in the random walk. The two plots share the observation cursor. Hover over a path in either graph to preview its partner, or click to pin both.

**Independent** limits let you inspect each group of paths. **Shared** limits give both plots the larger range so one unit has the same height on both. The setting works with either Theoretical or Auto scaling. Switching back to Ensemble or Ergodicity restores the previous process choice.

Add **+50** pairs and move the observation slider from 1 to 500. Each histogram shows one value per path at the selected time. Each keeps its own axes fixed, so watch how the walk spreads out as time passes. The table includes even the values outside the histogram limits.

In **Variance across paths over time**, compare the solid sample curves with the dashed theoretical curves. The walk gains one unit of variance per step. The AR(2) variance stays constant. Try the logarithmic scale to see the smaller values more clearly. Sample variance and SD need at least two pairs.

### 7. Can a stationary process have different long-run averages?

Open **Ergodicity**, choose **Random level + noise** and add **+50** paths. Select a few realization numbers. The dotted purple line shows the level drawn once for the selected path. The solid purple running mean tends toward that level as you average more observations. The orange ensemble mean tends toward zero as you add independent paths.

Every observation has the same population mean (0) and variance (2). Two observations on the same path share a level, so their covariance is 1 at every nonzero lag. The process is stationary, yet one long path cannot average away its own level. This is what it means here to lack mean ergodicity.

## Statistical conventions

The model is a zero-mean Gaussian AR(2) with unit innovation variance. The points are roots of the lag polynomial 1 − φ₁z − φ₂z². At or inside the unit circle, stationary simulations and diagnostics pause. The root radius is rounded to hundredths and the angle to degrees.

The simulator discards 1,500 burn-in observations. The upper realization plot shows the first 120 retained observations. Diagnostics use all 500. Spectra use cycles per observation and two-sided normalization, displaying the nonnegative half without doubling. The raw and Daniell estimates omit zero frequency. Startup and Reset use the Parzen window with maximum lag 50. The Daniell window starts at seven bins. Smoothing uses linear power before conversion to dB.

## Development and checks

The editor still opens with one conjugate pair. To try a mixed AR(3) model in R from the repository root, run the following.

```r
source("model.R")
model <- factor_model(list(pair_factor(1.25, 60, "A"),
                           list(id = "B", type = "real", root = 1.10)))
model$phi
model$positions
ar_variance(model)
```

| File | Responsibility |
| --- | --- |
| [app.R](app.R) | Shiny UI and session coordination |
| [model.R](model.R) | AR(2) lesson and diagnostic coordination |
| [R/root_factors.R](R/root_factors.R) | Ordered root factors and validated AR models |
| [R/model_requests.R](R/model_requests.R) | Shiny request limits and recoverable model and spectrum errors |
| [R/ar_model.R](R/ar_model.R) | Finite AR coefficients, roots, stationarity, variance, ACF, simulation and spectra |
| [R/simulation.R](R/simulation.R) | Seeded AR(p), random walk and random-level simulation |
| [R/ensemble.R](R/ensemble.R) | Random walk and random-level marginal and running mean theory |
| [R/spectral.R](R/spectral.R) | Reusable spectral estimators |
| [www/lab.js](www/lab.js) and [www/lab.css](www/lab.css) | Canvas rendering, controls and layout |
| [www/roots.js](www/roots.js) | Root drawing, pointer and slider edits, and factor-based readouts |
| [www/model-requests.js](www/model-requests.js) | Model revisions, pending batches and upper model label |
| [www/ensemble.js](www/ensemble.js) | Cross-sectional statistics and histograms |
| [www/ergodicity.js](www/ergodicity.js) | Path selection, highlighting and running sample moments |

`Rscript tests/check.R` runs numerical tests and compares browser ensemble calculations with R when Node.js and jsonlite are available. With Node.js installed, run `node tests/selection.js` and `node tests/request-ordering.js` for path selection, model labels and delayed replies. Run `node tests/root-rendering.js` from the repository root to exercise the browser renderer with R-generated fixtures. It uses Rscript and jsonlite. Node.js is optional for running the app.

## Planned lessons

The real-data fitting lesson and hosted deployment are future work.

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
