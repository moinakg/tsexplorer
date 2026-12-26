source("model.R")
base <- experiment(1.25, 60, 35)
fresh <- experiment(1.25, 60, 36)
near <- experiment(1.05, 60, 35)
root <- complex(real = base$rootReal, imaginary = base$rootImag)
stopifnot(
  abs(1 - base$phi[1] * root - base$phi[2] * root^2) < 1e-12,
  base$rootImag > 0, base$reciprocal == .8, near$reciprocal == 1 / 1.05,
  abs(base$frequency - 1/6) < 1e-12, near$frequency == base$frequency,
  experiment(1, 30, 35)$reciprocal == 1,
  isTRUE(all.equal(base$phi, c(.8, -.64))),
  length(base$trace) == 500, all(is.finite(base$trace)),
  identical(base$trace, experiment(1.25, 60, 35)$trace),
  !identical(base$trace, fresh$trace),
  identical(base$rho, fresh$rho),
  identical(base$theory, fresh$theory),
  length(base$acf) == 31, length(base$spectrum$db) == 251,
  is.null(experiment(1, 60, 35)$trace),
  is.null(experiment(.95, 60, 35)$theory)
)
# Independently solve the lag 0, 1 and 2 Yule-Walker equations.
for (fit in list(base, near, experiment(1.01, 15, 35), experiment(1.8, 135, 35))) {
  a <- fit$phi[1]
  b <- fit$phi[2]
  system_matrix <- rbind(c(1, -a, -b), c(-a, 1 - b, 0), c(-b, -a, 1))
  gamma0 <- solve(system_matrix, c(1, 0, 0))[1]
  stopifnot(isTRUE(all.equal(fit$variance, gamma0)),
            isTRUE(all.equal(fit$sd, sqrt(gamma0))))
}
stopifnot(near$variance > base$variance,
          identical(base$variance, fresh$variance),
          identical(base$sd, fresh$sd))
for (r in c(.95, 1)) {
  paused <- experiment(r, 60, 35)
  stopifnot(is.null(paused$variance), is.null(paused$sd))
}
# A batch ending at seed 45 must reproduce single requests for seeds 36–45.
batch <- experiment(1.25, 60, 45L, 10)
singles <- lapply(36:45, function(s) experiment(1.25, 60, s))
stopifnot(identical(batch$earlier, lapply(singles[1:9], `[[`, "trace")))
stopifnot(identical(batch$earlierWalk, lapply(singles[1:9], `[[`, "walk")))
stopifnot(identical(batch$earlierLevel, lapply(singles[1:9], `[[`, "level")))
batch$earlierLevel <- NULL
batch$earlierWalk <- NULL
batch$earlier <- NULL
stopifnot(identical(batch, singles[[10]]))
large <- experiment(1.05, 30, 85, 50)
stopifnot(length(large$earlier) == 49,
          all(lengths(large$earlier) == 500),
          identical(large$earlier[[1]], experiment(1.05, 30, 36)$trace),
          identical(large$trace, experiment(1.05, 30, 85)$trace),
          is.null(experiment(1, 60, 85, 50)$earlier),
          is.null(experiment(.9, 60, 85, 50)$trace))
# Preserve the original AR filter exactly and independently recover the
# retained innovations from both paths, including the first walk step.
set.seed(35)
shocks <- rnorm(2000)
stopifnot(identical(base$level$z, rnorm(1)),
          identical(base$level$values, base$level$z + tail(shocks, 500)),
          identical(base$level, near$level), !identical(base$level$z, fresh$level$z),
          identical(base$levelTheory, fresh$levelTheory),
          identical(large$earlierLevel[[1]], fresh$level),
          is.null(experiment(1, 60, 35)$level),
          is.null(experiment(.95, 60, 35)$levelTheory))
level <- base$levelTheory
stopifnot(level$mean == 0, level$variance == 2, level$sd == sqrt(2),
          isTRUE(all.equal(level$gaussian, dnorm(seq(-4, 4, length.out = 201) * sqrt(2), sd = sqrt(2)))))
legacy <- tail(as.numeric(filter(shocks, base$phi, method = "recursive")), 500)
stopifnot(identical(base$trace, legacy),
          isTRUE(all.equal(diff(c(0, base$walk)), tail(shocks, 500))),
          identical(base$walk, near$walk), !identical(base$walk, fresh$walk),
          identical(base$walkTheory, fresh$walkTheory),
          identical(large$earlierWalk[[1]], fresh$walk),
          identical(large$walk, experiment(1.25, 60, 85)$walk),
          is.null(experiment(1, 60, 35)$walk),
          is.null(experiment(.95, 60, 35)$walkTheory))
for (t in c(1, 2, 10, 250, 500)) {
  # The shared level contributes one to every covariance, noise only to the diagonal.
  stopifnot(isTRUE(all.equal(level$meanVariance[t], mean(1 + diag(t)))))
  # Cov(X_i, X_j) = min(i,j) for a unit-increment walk.
  cov_walk <- outer(seq_len(t), seq_len(t), pmin)
  w <- base$walkTheory
  stopifnot(w$mean == 0, w$variance[t] == t, w$sd[t] == sqrt(t),
            isTRUE(all.equal(w$meanVariance[t], mean(cov_walk))),
            isTRUE(all.equal(w$gaussian / w$sd[t],
                             dnorm(seq(-4, 4, length.out = 201) * sqrt(t), sd = sqrt(t)))))
}
grid <- seq(-4, 4, length.out = 201) * base$sd
stopifnot(isTRUE(all.equal(base$gaussian, dnorm(grid, sd = base$sd))),
          identical(base$gaussian, fresh$gaussian),
          is.null(experiment(1, 60, 35)$gaussian))
# Compare the actual browser calculation with independent column-wise R results.
# Node is optional for the R-only local setup.
if (nzchar(Sys.which("node")) && requireNamespace("jsonlite", quietly = TRUE)) {
  fixture <- rbind(c(1, 10, -4, 7), c(3, 10, 0, 8), c(8, 10, -2, 15))
  script <- tempfile(fileext = ".js")
  for (x in list(fixture, fixture[1:2, ], fixture[3, , drop = FALSE],
                 do.call(rbind, lapply(singles, `[[`, "trace")),
                 do.call(rbind, lapply(singles, function(x) x$level$values)),
                 do.call(rbind, lapply(singles, `[[`, "walk")))) {
    writeLines(c(readLines("www/ensemble.js"),
                 sprintf("console.log(JSON.stringify(ensembleStats(%s)));",
                         jsonlite::toJSON(x, digits = NA))), script)
    stats <- jsonlite::fromJSON(paste(system2("node", script, stdout = TRUE), collapse = ""))
    stopifnot(isTRUE(all.equal(stats$mean, colMeans(x))))
    if (nrow(x) == 1) stopifnot(is.null(stats$sd), is.null(stats$variance))
    else stopifnot(isTRUE(all.equal(stats$sd, apply(x, 2, sd))),
                   isTRUE(all.equal(stats$variance, apply(x, 2, var))))
  }
  # Check the running statistics used by both time-average lessons at every cursor position.
  for (values in list(base$trace, base$level$values)) {
    writeLines(c(readLines("www/ergodicity.js"),
                 sprintf("console.log(JSON.stringify(runningMoments(%s)));",
                         jsonlite::toJSON(values, digits = NA))), script)
    moments <- jsonlite::fromJSON(paste(system2("node", script, stdout = TRUE), collapse = ""))
    for (i in seq_along(values)) {
      prefix <- values[seq_len(i)]
      stopifnot(isTRUE(all.equal(moments$mean[i], mean(prefix))),
                isTRUE(all.equal(moments$variance[i], var(prefix))),
                isTRUE(all.equal(moments$sd[i], sd(prefix))))
    }
  }
  # Include both endpoints, a bin boundary and two out-of-range observations.
  writeLines(c(readLines("www/ensemble.js"),
               "console.log(JSON.stringify(marginalHistograms([[-2,0],[2,0],[-3,0],[3,0]],2,0.2,4)));"),
             script)
  h <- jsonlite::fromJSON(system2("node", script, stdout = TRUE))
  stopifnot(all(h$columns$outside == c(2, 0)), h$peak == 1,
            all(h$columns$density[[1]] == c(.25, 0, 0, .25)),
            all(h$columns$density[[2]] == c(0, 0, 1, 0)))
  unlink(script)
  message("Browser ensemble checks passed")
} else message("Skipping browser ensemble checks (requires Node and jsonlite)")
# Spectral estimators consume the supplied series without drawing innovations.
spectral_fits <- list(base, near, experiment(1.01, 15, 35))
original <- serialize(base, NULL)
rng <- .Random.seed
raw <- raw_periodogram(base$trace)
legacy_power <- Mod(fft(base$trace - mean(base$trace))[2:251])^2 / 500
legacy_db <- vapply(1:250, function(k) {
  10 * log10(mean(legacy_power[max(1, k - 3):min(250, k + 3)]))
}, numeric(1))
stopifnot(identical(daniell_spectrum(base$trace, 1), raw),
          identical(power_db(daniell_spectrum(base$trace)$density), legacy_db),
          identical(spectral_estimate(base$trace, "daniell")$db, legacy_db),
          identical(base$spectrum, spectral_estimate(base$trace)),
          identical(base$spectrum$method, "parzen"), base$spectrum$bandwidth == 50,
          identical(base$spectrum$linear, parzen_spectrum(base$trace, 50)$density),
          spectral_estimate(base$trace[1:20])$bandwidth == 19,
          identical(raw$frequency, (1:250)/500))

# Direct DFT and Parseval for both even and odd sample lengths.
for (x in list(c(3, 7, -2, 4, 0, 6), c(5, -1, 7, 3, 5))) {
  n <- length(x)
  centered <- x - mean(x)
  p <- raw_periodogram(x)
  direct <- vapply(p$frequency, function(f) {
    Mod(sum(centered * exp(-2i*pi*f*seq_len(n))))^2 / n
  }, numeric(1))
  total <- sum(p$density * ifelse(p$frequency == .5, 1, 2))
  stopifnot(isTRUE(all.equal(p$density, direct)),
            isTRUE(all.equal(total, sum(centered^2))))
}

# Known weights at h/4. Compute covariance sums directly, without acf().
u <- c(0, .25, .5, .75, 1, 1.25)
parzen <- c(1, .71875, .25, .03125, 0, 0)
bartlett <- c(1, .75, .5, .25, 0, 0)
stopifnot(all(parzen_weight(u) == parzen), all(parzen_weight(-u) == parzen),
          all(bartlett_weight(u) == bartlett), all(bartlett_weight(-u) == bartlett))
x <- c(4, 1, -2, 5, 4, 8, 0, 3)
y <- x - mean(x)
covariances <- vapply(0:4, function(h) {
  i <- seq_len(length(y) - h)
  sum(y[i] * y[i+h]) / length(y)
}, numeric(1))
for (method in c("parzen", "bartlett")) {
  w <- if (method == "parzen") parzen else bartlett
  estimate <- if (method == "parzen") parzen_spectrum(x, 4) else bartlett_spectrum(x, 4)
  # Fourier transform of the full symmetric sequence at lags -4 through 4.
  reference <- vapply((0:4)/8, function(f) {
    h <- -4:4
    Re(sum(covariances[abs(h)+1] * w[abs(h)+1] * exp(-2i*pi*f*h)))
  }, numeric(1))
  stopifnot(identical(estimate$frequency, (0:4)/8),
            isTRUE(all.equal(estimate$density, reference)))
}
for (fit in spectral_fits) {
  area <- integrate(function(f) ar2_density(fit$phi, f), -.5, .5, rel.tol = 1e-10)
  stopifnot(isTRUE(all.equal(area$value, fit$variance, tolerance = 1e-8)))
  for (method in list(parzen_spectrum, bartlett_spectrum)) {
    for (m in c(5, 50, 200)) {
      power <- method(fit$trace, m)$density
      stopifnot(length(power) == 251, all(is.finite(power)), all(power >= 0))
    }
  }
}
stopifnot(identical(original, serialize(base, NULL)), identical(rng, .Random.seed),
          all(power_db(c(.01, 1, 100)) == c(-20, 0, 20)),
          all(is.finite(power_db(c(1, 0, -.Machine$double.eps)))),
          inherits(try(power_db(c(1, -1e-6)), silent = TRUE), "try-error"),
          inherits(try(daniell_spectrum(x, 2), silent = TRUE), "try-error"),
          inherits(try(parzen_spectrum(x, length(x)), silent = TRUE), "try-error"))
for (r in c(.9, 1)) {
  paused <- experiment(r, 60, 35)
  stopifnot(is.null(paused$spectrum), is.null(paused$theory))
}
# Spectral edits operate on the same realization in both display scales.
for (method in c("raw", "daniell", "parzen", "bartlett")) {
  width <- switch(method, raw = 0, daniell = 51, 200)
  edited <- experiment(1.25, 60, 35, method = method, bandwidth = width)
  stopifnot(identical(edited$trace, base$trace), identical(edited$seed, base$seed),
            identical(edited$acf, base$acf), identical(edited$theory, base$theory),
            identical(edited$spectrum, spectral_estimate(base$trace, method, width)),
            identical(edited$spectrum$db, power_db(edited$spectrum$linear)))
}
interior <- optimize(function(f) ar2_density(base$phi, f), c(0, .5),
                     maximum = TRUE, tol = 1e-10)
stopifnot(abs(base$peak - interior$maximum) < 1e-7, base$peak < base$frequency,
          experiment(1.8, 15, 35)$peak == 0, experiment(1.8, 165, 35)$peak == .5,
          is.null(experiment(1, 60, 35)$peak))
stopifnot(abs(base$systemPeriod - 6) < 1e-12,
          abs(base$peakPeriod * base$peak - 1) < 1e-12,
          is.null(experiment(1.8, 15, 35)$peakPeriod),
          experiment(1.8, 165, 35)$peakPeriod == 2,
          is.null(experiment(.9, 60, 35)$systemPeriod))
for (method in c("raw", "daniell", "parzen", "bartlett")) {
  s <- spectral_estimate(base$trace, method, if (method == "daniell") 7 else 50)
  stopifnot(s$peak == s$frequency[which.max(s$db)], s$period == 1 / s$peak)
}
dc <- spectral_estimate(rep(1, 100), "bartlett", 10)
nyquist <- spectral_estimate(rep(c(-1, 1), 50), "raw", 0)
stopifnot(dc$peak == 0, is.null(dc$period), nyquist$peak == .5, nyquist$period == 2)
message("Spectral checks passed")
message("AR(2) checks passed")

# The text fixture preserves every bit of the pre-refactor seed-35 paths
# (commit 5ca8156, 1,500 burn-in, next draw Z after 2,000 innovations).
original <- read.csv("tests/fixtures/seed35.csv")
stopifnot(identical(base$trace, original$ar), identical(base$walk, original$walk),
          identical(base$level$values, original$random_level),
          identical(base$level$z, 0x1.959931cd100e4p-4),
          identical(ar_simulate(base$phi, seed = 35), original$ar))

pair <- function(radius, degrees) radius * exp(c(-1i, 1i) * degrees * pi / 180)
opening <- pair(1.25, 60)
stopifnot(isTRUE(all.equal(ar_coefficients(opening), c(.8, -.64))),
          isTRUE(all.equal(ar_coefficients(c(1/.95, opening)), c(1.75, -1.4, .608))),
          isTRUE(all.equal(ar_coefficients(c(1.25, -1.25)), c(0, .64))),
          isTRUE(all.equal(ar_coefficients(rep(1.25, 2)), c(1.6, -.64))))
for (r in c(1.25, -1.25, 1.01)) {
  a <- ar_coefficients(r)
  stopifnot(a == 1/r, isTRUE(all.equal(ar_acf(a), a^(0:30))),
            isTRUE(all.equal(ar_variance(a, 2), 2/(1-a^2))),
            ar_spectral_peaks(a)$frequency == (if (r > 0) 0 else .5))
}

# Two distinct repeated real factors can split into unmatched complex roots.
repeated <- ar_coefficients(c(1.25, 1.25, 1.5, 1.5))
recovered <- ar_roots(repeated)
stopifnot(ar_stationary(recovered), all(Conj(recovered) %in% recovered),
          max(abs(ar_coefficients(recovered) - repeated)) < 1e-10)

# Check multiplicity by consuming one recovered root per supplied root.
# Independent spectral reference uses the original lag factors directly.
fixtures <- list(1.25, -1.25, opening, c(1.2,-1.2), c(1.1,1.8), rep(1.25,2),
                 c(1/.95,opening), rep(1.25,3), c(1.25,1.25,1.5,1.5), c(-1.4,1.3,1.6,2),
                 c(opening,1.4,-1.6), rep(opening,2), c(pair(1.05,30),pair(1.1,90)),
                 c(opening,pair(1.1,90),pair(1.35,135)),
                 unlist(lapply(c(20,50,80,110,150), function(a) pair(1.45,a))))
for (roots in fixtures) {
  phi <- ar_coefficients(roots)
  recovered <- ar_roots(phi)
  stopifnot(ar_stationary(roots), length(phi) == length(roots),
            isTRUE(all.equal(ar_coefficients(recovered), phi, tolerance = 1e-7)))
  for (z in roots) {
    i <- which.min(Mod(recovered - z))
    stopifnot(length(i) == 1, Mod(recovered[i] - z) < 1e-5)
    recovered <- recovered[-i]
  }
  stopifnot(!length(recovered))
  reference <- function(f) {
    value <- 1
    for (z in roots) value <- value * (1 - exp(-2i*pi*f)/z)
    2 / Mod(value)^2
  }
  f <- seq(-.5,.5,length.out = 501)
  area <- integrate(reference, -.5, .5, rel.tol = 1e-10)$value
  stopifnot(isTRUE(all.equal(ar_density(phi, f, 2), reference(f), tolerance = 1e-9)),
            isTRUE(all.equal(ar_variance(phi, 2), area, tolerance = 1e-9)),
            isTRUE(all.equal(ar_acf(phi, 3), unname(ARMAacf(ar = phi, lag.max = 3)))),
            length(ar_simulate(phi, n = 100, seed = 35)) == 100)
}

# Old analytical AR(2) peak as an oracle for the numerical search.
ar2_peak <- function(phi) {
  vertex <- -phi[1] * (1 - phi[2]) / (4 * phi[2])
  acos(max(-1, min(1, vertex))) / (2 * pi)
}
for (radius in c(1.01,1.25,1.8)) for (angle in c(15,30,60,90,135,165)) {
  phi <- ar_coefficients(pair(radius,angle))
  peaks <- ar_spectral_peaks(phi)
  stopifnot(nrow(peaks) == 1, abs(peaks$frequency - ar2_peak(phi)) < 1e-7)
}
# Adjacent powers can round to the same value near a true endpoint peak.
for (a in c(1e-9, -1e-9, 1e-15, -1e-15)) {
  weak <- ar_spectral_peaks(a)
  stopifnot(nrow(weak) == 1, weak$frequency == (if (a > 0) 0 else .5),
            isTRUE(all.equal(weak$density, 1/(1-abs(a))^2)))
}
# Weak higher lags can have both interior and endpoint maxima.
weak <- ar_spectral_peaks(c(0, 0, 1e-9))
stopifnot(nrow(weak) == 2, weak$frequency[1] == 0,
          abs(weak$frequency[2] - 1/3) < 1e-8)
edges <- ar_spectral_peaks(c(0,.64))
stopifnot(identical(edges$frequency, c(0,.5)), is.na(edges$period[1]), edges$period[2] == 2,
          !nrow(ar_spectral_peaks(0)), nrow(ar_spectral_peaks(ar_coefficients(rep(opening,2)))) == 1)
for (angles in list(c(30,90), c(60,60.5))) {
  roots <- c(pair(1.001,angles[1]), pair(1.001,angles[2]))
  peaks <- ar_spectral_peaks(ar_coefficients(roots), 2)
  ref <- function(f) 2 / Mod(prod(1 - exp(-2i*pi*f)/roots))^2
  expected <- vapply(angles/360, function(f)
    optimize(ref, f + c(-.0005,.0005), maximum = TRUE, tol = 1e-12)$maximum, numeric(1))
  stopifnot(nrow(peaks) == 2, max(abs(peaks$frequency - expected)) < 1e-7,
            all(peaks$period == 1/peaks$frequency),
            isTRUE(all.equal(peaks$density, vapply(peaks$frequency, ref, numeric(1)), tolerance = 1e-7)))
}

# Longer histories must only change initialization of the AR recursion.
before <- .Random.seed
inputs <- paired_inputs(35, 500, 1500)
for (burn in c(0, 1500, 3000)) {
  extra <- paired_inputs(35, 500, burn)
  stopifnot(identical(inputs$shocks, extra$shocks), identical(inputs$z, extra$z),
            identical(tail(extra$history, min(burn,1500)), tail(inputs$history, min(burn,1500))))
  for (phi in list(base$phi, .8, ar_coefficients(c(1.35,opening)))) {
    x <- simulate_paths(35, phi, burn = burn, innovation_variance = 4)
    stopifnot(identical(x$level, base$level), identical(x$walk, base$walk),
              identical(x$ar, 2 * ar_simulate(phi, seed = 35, burn_in = burn)))
  }
}
stopifnot(identical(before, .Random.seed))
for (n in c(100,500,1000)) {
  x <- simulate_paths(35, .5, n, burn = 3000)
  stopifnot(length(x$ar) == n, length(x$walk) == n, length(x$level$values) == n,
            identical(x$ar, ar_simulate(.5, n, 35, burn_in = 3000)),
            identical(x$level, simulate_paths(35, base$phi, n)$level))
}
for (roots in list(1.001, rep(1.005,2), rep(1.01,3))) {
  phi <- ar_coefficients(roots)
  burn <- ar_burn_in(ar_roots(phi))
  warm <- ar_simulate(phi, seed = 35)
  longer <- ar_simulate(phi, seed = 35, burn_in = 2*burn)
  stopifnot(burn > 1500, max(abs(warm - longer)) < 1e-6 * sqrt(ar_variance(phi)))
}
for (i in 1:49) {
  single <- simulate_paths(35+i, large$phi)
  stopifnot(identical(large$earlier[[i]], single$ar),
            identical(large$earlierWalk[[i]], single$walk),
            identical(large$earlierLevel[[i]], single$level))
}

fails <- function(expr) inherits(try(expr, silent = TRUE), "try-error")
stopifnot(identical(ar_root_position(c(.99,1-1e-9,-1,1+1e-9,1.01)),
                    c("inside","boundary","boundary","boundary","outside")),
          !ar_stationary(pair(1,30)), ar_stationary(1+1e-9, tolerance = 0))
for (z in list(0, NA_real_, Inf, NaN, numeric(), 1+1i, c(1+1i,1-1.01i)))
  stopifnot(fails(ar_coefficients(z)))
for (phi in list(1,-1,1.1,ar_coefficients(pair(1,60)), NA_real_, Inf, numeric(), 1i))
  stopifnot(fails(ar_variance(phi)), fails(ar_acf(phi)), fails(ar_density(phi, .1)),
            fails(ar_spectral_peaks(phi)), fails(ar_simulate(phi, seed = 35)))
stopifnot(fails(ar_variance(ar_coefficients(rep(1.0001,2)))),
          fails(ar_variance(.5, 0)), fails(ar_acf(.5, -1)), fails(ar_stationary(2,-1)),
          fails(ar_density(.5, Inf)), fails(ar_spectral_peaks(.5, -1)),
          fails(ar_simulate(.5, 0, 35)), fails(ar_simulate(.5, 100, 1.5)),
          fails(ar_simulate(.5, 100, 35, burn_in = -2)))
message("General AR(p) and paired simulation checks passed")

# Phase 2 uses original factor geometry throughout a request.
source("R/model_requests.R")
real_factor <- function(id, root) list(id = id, type = "real", root = root)
request <- list(factors = list(pair_factor(1.25,60)), innovation_variance = 1,
                seed = 35L, count = 1L, n = 500L, revision = 7L, method = "parzen", width = 50L)
ask <- function(...) {
  changes <- list(...)
  request[names(changes)] <- changes
  model_response(request)
}
stopifnot(identical(model_response(request)$trace, original$ar),
          identical(ask(phi = 999, stationary = FALSE, validated = TRUE)$phi, base$phi))
# Local copies isolate instrumentation from the normal engine and other tests.
instrumented <- new.env(parent = globalenv())
sys.source("model.R", envir = instrumented)
sys.source("R/model_requests.R", envir = instrumented)
instrumented$calls <- 0L
instrumented$ar_roots <- function(phi) {
  instrumented$calls <- instrumented$calls + 1L
  ar_roots(phi)
}
batch_request <- modifyList(request, list(seed = 85L, count = 50L))
reply <- instrumented$model_response(batch_request)
stopifnot(is.null(reply$category), instrumented$calls == 0L, length(reply$earlier) == 49L,
          identical(reply$trace, experiment(1.25,60,85L)$trace),
          identical(reply$earlier[[1]], fresh$trace), identical(reply$earlierWalk[[1]], fresh$walk),
          identical(reply$earlierLevel[[1]], fresh$level))

a <- pair_factor(1.25,60)
b <- real_factor("B",1.1)
c1 <- real_factor("C",-1.1)
for (factors in list(list(b), list(a), list(a,b), list(b,c1),
                     list(a, pair_factor(1.25,60,"D")), list(a, pair_factor(1.25,90,"D")),
                     list(a,b,c1))) {
  model <- factor_model(factors, 2)
  p <- model$phi
  stopifnot(identical(model$factors, factors), model$order == length(p),
            model$stationary, all(model$positions == "outside"),
            isTRUE(all.equal(p, ar_coefficients(model$roots))),
            isTRUE(all.equal(ar_variance(model), ar_variance(p,2))),
            identical(ar_acf(model), ar_acf(p)),
            identical(ar_density(model, .2), ar_density(p,.2,2)),
            identical(ar_spectral_peaks(model), ar_spectral_peaks(p,2)),
            identical(ar_simulate(model, seed = 35), ar_simulate(p, seed = 35, innovation_variance = 2)))
  forward <- model_experiment(model, 35)
  reverse <- model_experiment(factor_model(rev(factors),2), 35)
  stopifnot(identical(forward$phi, reverse$phi),
            identical(forward$variance, reverse$variance),
            identical(forward$peak, reverse$peak),
            identical(forward$trace, reverse$trace),
            identical(forward$walk, base$walk), identical(forward$level, base$level))
}
# Opposite roots produce equal endpoint maxima. Display order must not
# break that tie or alter the variance of a more sensitive polynomial.
for (values in list(c(1.10,1.25,-1.10,-1.25), c(1.05,1.06,1.07,1.08))) {
  factors <- unname(Map(real_factor, LETTERS[1:4], values))
  expected <- model_experiment(factor_model(factors), 35)
  if (any(values < 0)) stopifnot(expected$peak == 0)
  for (i in 1:4) for (j in setdiff(1:4,i)) for (k in setdiff(1:4,c(i,j))) {
    indices <- c(i,j,k,setdiff(1:4,c(i,j,k)))
    reordered <- factor_model(factors[indices])
    actual <- model_experiment(reordered, 35)
    stopifnot(identical(reordered$factors, factors[indices]),
              all(reordered$roots == values[indices]),
              identical(actual$phi, expected$phi),
              identical(actual$variance, expected$variance),
              identical(actual$peak, expected$peak),
              identical(actual$trace, expected$trace))
  }
}
stopifnot(factor_model(list(b,c1))$phi[1] == 0)
for (r in c(1.05,1.1,1.15)) {
  moved <- factor_model(list(b, real_factor("C", r)))
  stopifnot(moved$order == 2, identical(moved$factors[[1]], b),
            moved$factors[[2]]$id == "C", all(moved$roots == c(1.1,r)))
}
for (invalid in list(list(), list(a,a), list(real_factor("",1.1)), list(real_factor("A",0)),
                     list(real_factor("A", Inf)), list(list(id="A",type="invalid")),
                     list(pair_factor(1.9,60)), list(pair_factor(1.1,10)),
                     list(pair_factor(.9,NaN)), list(a,b,c1,real_factor("D",1.5)))) {
  failure <- ask(factors = invalid)
  stopifnot(failure$category == "validation", failure$revision == 7L,
            nzchar(failure$message), is.null(failure$trace))
}
for (failure in list(ask(n=100), ask(seed=1.5), ask(seed=0), ask(count=2), ask(width=201),
                     ask(innovation_variance=0), ask(innovation_variance=Inf), ask(factors=NULL))) {
  stopifnot(identical(failure$category,"validation"), identical(failure$revision,7L))
}
for (r in c(-1,1,1+1e-9,.99)) {
  paused <- ask(factors = list(real_factor("A",r)))
  stopifnot(identical(paused$stationary,FALSE), is.null(paused$category),
            is.null(paused$trace), paused$positions == (if (r == .99) "inside" else "boundary"))
}
stress <- lapply(LETTERS[1:4],real_factor, root=1.01)
stress_reply <- ask(factors=stress)
stopifnot(isTRUE(stress_reply$stationary), all(stress_reply$positions == "outside"),
          identical(stress_reply$category, "numerical") || length(stress_reply$trace) == 500)
# Exercise failure handling independently of the platform's condition estimate.
instrumented$ar_variance <- function(...) stop("forced numerical failure")
failed <- instrumented$model_response(batch_request)
stopifnot(failed$category == "numerical", failed$stationary, failed$revision == 7L,
          is.null(failed$trace), is.null(failed$earlier), is.null(failed$seed))
rm("ar_variance", envir = instrumented)
instrumented$ar_spectral_peaks <- function(...) data.frame(frequency=numeric(), density=numeric())
empty <- instrumented$model_response(request)
stopifnot(is.null(empty$category), length(empty$trace)==500, is.null(empty$peak), is.null(empty$peakPeriod))
saved <- list(revision=7L,trace=base$trace)
edit <- list(revision=7L, method="daniell",width=7L)
stopifnot(identical(spectral_response(edit,saved)$spectrum, spectral_estimate(base$trace,"daniell")),
          spectral_response(edit,NULL)$category == "stale",
          spectral_response(modifyList(edit,list(revision=6L)),saved)$category == "stale")
message("Factor models, request validation and error recovery checks passed")

# Ordered system references are also available while causal plots are paused.
opposite <- ask(factors = list(real_factor("X",1.25), real_factor("Y",-1.25)))
stopifnot(identical(opposite$phi, c(0, .8^2)),
          identical(vapply(opposite$systems, `[[`, "", "id"), c("X","Y")),
          identical(vapply(opposite$systems, `[[`, 0, "reciprocal"), c(.8,-.8)),
          identical(vapply(opposite$systems, `[[`, 0, "frequency"), c(0,.5)),
          is.null(opposite$systems[[1]]$period), opposite$systems[[2]]$period == 2,
          base$systems[[1]]$frequency == 1/6, base$systems[[1]]$period == 6,
          base$systems[[1]]$reciprocal == base$reciprocal)
paused <- ask(factors = list(real_factor("Z",-1)))
stopifnot(is.null(paused$trace), paused$systems[[1]]$frequency == .5,
          paused$systems[[1]]$reciprocal == -1, paused$positions == "boundary")
message("Ordered root display references passed")

# A radius edit during a (1, 90°) preview keeps the committed angle and seed.
radius_edit <- ask(factors = list(pair_factor(1.05, 60)))
stopifnot(radius_edit$stationary, radius_edit$seed == 35,
          isTRUE(all.equal(radius_edit$phi, c(1/1.05, -1/1.05^2))),
          radius_edit$systems[[1]]$frequency == 1/6,
          identical(radius_edit$trace, near$trace))
