source("R/spectral.R", local = TRUE)
source("R/ar_model.R", local = TRUE)
source("R/ensemble.R", local = TRUE)

# Retain the original density entry point for AR(2) lesson callers.
ar2_density <- ar_density

# Roots of 1 - phi1*z - phi2*z^2, expressed in polar coordinates.
# seed identifies the latest path, including for a batch.
experiment <- function(radius, angle, seed, count = 1L,
                       method = "parzen", bandwidth = NULL) {
  stopifnot(count %in% c(1L, 10L, 50L), seed >= count)
  theta <- angle * pi / 180
  phi <- ar_pair_coefficients(radius, theta)
  root <- radius * exp(1i * theta)
  result <- list(radius = radius, angle = angle, seed = seed, phi = phi,
                 rootReal = Re(root), rootImag = Im(root),
                 reciprocal = 1 / radius, frequency = theta / (2 * pi))
  if (!ar_stationary(c(root, Conj(root)))) return(result)

  result$variance <- ar_variance(phi)
  result$sd <- sqrt(result$variance)
  result$gaussian <- dnorm(seq(-4, 4, length.out = 201)) / result$sd

  # Keep the original lesson's fixed history for every slider position.
  pairs <- lapply(seq.int(seed - count + 1L, seed), simulate_paths, phi = phi, burn = 1500L)
  if (count > 1L) {
    result$earlier <- lapply(pairs[-count], `[[`, "ar")
    result$earlierLevel <- lapply(pairs[-count], `[[`, "level")
    result$earlierWalk <- lapply(pairs[-count], `[[`, "walk")
  }
  series <- pairs[[count]]$ar
  n <- length(series)
  result$level <- pairs[[count]]$level
  result$levelTheory <- level_moments(n)
  result$walk <- pairs[[count]]$walk
  result$walkTheory <- walk_moments(n)
  result$trace <- series
  result$acf <- as.numeric(acf(series, lag.max = 30, plot = FALSE)$acf)
  result$rho <- ar_acf(phi)

  result$theoryLinear <- ar_density(phi, (0:500) / 1000)
  result$theory <- power_db(result$theoryLinear)
  peaks <- ar_spectral_peaks(phi)
  result$peak <- peaks$frequency[which.max(peaks$density)]
  result$peakPeriod <- spectral_period(result$peak)
  result$systemPeriod <- spectral_period(result$frequency)
  result$spectrum <- spectral_estimate(series, method, bandwidth)
  result
}
