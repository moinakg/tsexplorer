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
  length(base$acf) == 31, length(base$spectrum$db) == 250,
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
          identical(base$spectrum$db, legacy_db),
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
