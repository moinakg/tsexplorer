source("R/spectral.R", local = TRUE)
source("R/ar_model.R", local = TRUE)
source("R/ensemble.R", local = TRUE)

# Retain the original density entry point for AR(2) lesson callers.
ar2_density <- ar_density

# Roots of 1 - phi1*z - phi2*z^2, expressed in polar coordinates.
# seed identifies the latest path, including for a batch.
experiment <- function(radius, angle, seed, count = 1L,
                       method = "parzen", bandwidth = NULL) {
  model <- factor_model(list(pair_factor(radius, angle)))
  model_experiment(model, seed, count, method, bandwidth)
}

# One nonnegative reference frequency per factor. Keep multiplicity and IDs
# even when two factors have the same frequency or root.
factor_system <- function(f) {
  if (f$type == "real") {
    frequency <- if (f$root > 0) 0 else .5
    reciprocal <- 1 / f$root
  } else {
    frequency <- f$angle_degrees / 360
    reciprocal <- 1 / f$radius
  }
  list(id = f$id, reciprocal = reciprocal, frequency = frequency,
       period = spectral_period(frequency))
}

# Preserve the original single-pair fields for existing R lesson callers.
model_geometry <- function(model) {
  result <- model[c("factors", "phi", "order", "positions", "stationary", "innovation_variance")]
  result$systems <- lapply(model$factors, factor_system)
  f <- model$factors[[1]]
  if (length(model$factors) == 1L && f$type == "complex_pair") {
    result$radius <- f$radius
    result$angle <- f$angle_degrees
    result$rootReal <- Re(model$roots[1])
    result$rootImag <- Im(model$roots[1])
    result$reciprocal <- 1/f$radius
    result$frequency <- f$angle_degrees * pi / 180 / (2*pi)
  }
  result
}

strongest_peak <- function(peaks) {
  if (!nrow(peaks)) return(NULL)
  peaks$frequency[which.max(peaks$density)]
}

model_experiment <- function(model, seed, count = 1L, method = "parzen", bandwidth = NULL,
                             n = 500L) {
  stopifnot(inherits(model, "ar_factor_model"), count %in% c(1L, 10L, 50L), seed >= count)
  result <- model_geometry(model)
  result$seed <- seed
  if (!model$stationary) return(result)

  result$variance <- ar_variance(model)
  result$sd <- sqrt(result$variance)
  result$gaussian <- dnorm(seq(-4, 4, length.out = 201)) / result$sd

  # Keep the original lesson's fixed history for every slider position.
  burn <- if (!is.null(result$radius)) 1500L else ar_burn_in(model$roots)
  pairs <- lapply(seq.int(seed - count + 1L, seed), simulate_paths, phi = model, n = n, burn = burn)
  if (count > 1L) {
    result$earlier <- lapply(pairs[-count], `[[`, "ar")
    result$earlierLevel <- lapply(pairs[-count], `[[`, "level")
    result$earlierWalk <- lapply(pairs[-count], `[[`, "walk")
  }
  series <- pairs[[count]]$ar
  result$level <- pairs[[count]]$level
  result$levelTheory <- level_moments(n)
  result$walk <- pairs[[count]]$walk
  result$walkTheory <- walk_moments(n)
  result$trace <- series
  result$acf <- as.numeric(acf(series, lag.max = 30, plot = FALSE)$acf)
  result$rho <- ar_acf(model)

  result$theoryLinear <- ar_density(model, (0:500) / 1000)
  result$theory <- power_db(result$theoryLinear)
  result$peak <- strongest_peak(ar_spectral_peaks(model))
  if (!is.null(result$peak)) result$peakPeriod <- spectral_period(result$peak)
  if (!is.null(result$frequency)) result$systemPeriod <- spectral_period(result$frequency)
  result$spectrum <- spectral_estimate(series, method, bandwidth)
  result
}
