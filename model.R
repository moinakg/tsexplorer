source("R/spectral.R", local = TRUE)
source("R/simulation.R", local = TRUE)
source("R/ensemble.R", local = TRUE)

# Unit innovation variance, with frequency in cycles per observation.
ar2_density <- function(phi, frequency) {
  z <- exp(-2i * pi * frequency)
  1 / Mod(1 - phi[1] * z - phi[2] * z^2)^2
}

# For a conjugate pair phi2 < 0. Minimize the quadratic denominator
# in cos(2*pi*f), restricting its vertex to the attainable interval.
ar2_peak <- function(phi) {
  vertex <- -phi[1] * (1 - phi[2]) / (4 * phi[2])
  acos(max(-1, min(1, vertex))) / (2 * pi)
}

# Roots of 1 - phi1*z - phi2*z^2, expressed in polar coordinates.
# seed identifies the latest path, including for a batch.
experiment <- function(radius, angle, seed, count = 1L,
                       method = "daniell", bandwidth = 7L) {
  stopifnot(count %in% c(1L, 10L, 50L), seed >= count)
  theta <- angle * pi / 180
  phi <- c(2 * cos(theta) / radius, -1 / radius^2)
  root <- radius * exp(1i * theta)
  result <- list(radius = radius, angle = angle, seed = seed, phi = phi,
                 rootReal = Re(root), rootImag = Im(root),
                 reciprocal = 1 / radius, frequency = theta / (2 * pi))
  if (radius <= 1) return(result)

  # Unconditional variance for unit-variance innovations.
  result$variance <- (1 - phi[2]) /
    ((1 + phi[2]) * ((1 - phi[2])^2 - phi[1]^2))
  result$sd <- sqrt(result$variance)
  result$gaussian <- dnorm(seq(-4, 4, length.out = 201)) / result$sd

  pairs <- lapply(seq.int(seed - count + 1L, seed), simulate_paths, phi = phi)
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
  result$rho <- unname(ARMAacf(ar = phi, lag.max = 30))

  result$theoryLinear <- ar2_density(phi, (0:500) / 1000)
  result$theory <- power_db(result$theoryLinear)
  result$peak <- ar2_peak(phi)
  result$peakPeriod <- spectral_period(result$peak)
  result$systemPeriod <- spectral_period(result$frequency)
  result$spectrum <- spectral_estimate(series, method, bandwidth)
  result
}
