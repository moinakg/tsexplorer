# Two-sided power per cycle/observation, reported on nonnegative frequencies.
# Input is one regularly sampled real series. Never double positive ordinates.
spectral_series <- function(x) {
  if (!is.numeric(x) || !is.null(dim(x)) || length(x) < 2L || any(!is.finite(x)))
    stop("Expected a univariate series with at least two finite observations.")
  as.numeric(x)
}

raw_periodogram <- function(x) {
  x <- spectral_series(x)
  n <- length(x)
  k <- seq_len(n %/% 2L)  # omit DC, include Nyquist only for even n
  power <- Mod(stats::fft(x - mean(x))[k + 1L])^2 / n
  data.frame(frequency = k / n, density = power)
}

daniell_spectrum <- function(x, span = 7L) {
  if (!is.numeric(span) || length(span) != 1L || !is.finite(span) ||
      span < 1 || span %% 2 != 1)
    stop("Daniell span must be a positive odd integer.")
  spectrum <- raw_periodogram(x)
  if (span == 1) return(spectrum)
  power <- spectrum$density
  m <- (span - 1) / 2
  spectrum$density <- vapply(seq_along(power), function(k) {
    mean(power[max(1, k - m):min(length(power), k + m)])
  }, numeric(1))
  spectrum
}

parzen_weight <- function(u) {
  u <- abs(u)
  ifelse(u <= 0.5, 1 - 6*u^2 + 6*u^3, 2 * pmax(1 - u, 0)^3)
}

bartlett_weight <- function(u) pmax(1 - abs(u), 0)

# Only forgive floating-point noise relative to the scale of the calculation.
checked_power <- function(power, magnitude = max(abs(power))) {
  if (any(!is.finite(power))) stop("Non-finite spectral density.")
  if (any(power < -64 * .Machine$double.eps * magnitude))
    stop("Spectral density is materially negative.")
  pmax(power, 0)
}

lag_window_spectrum <- function(x, bandwidth, weight) {
  x <- spectral_series(x)
  n <- length(x)
  if (!is.numeric(bandwidth) || length(bandwidth) != 1L || !is.finite(bandwidth) ||
      bandwidth < 1 || bandwidth >= n || bandwidth != floor(bandwidth))
    stop("Lag bandwidth must be an integer from 1 to N - 1.")
  # acf(type = "covariance") demeans and divides every lag sum by N.
  gamma <- as.numeric(stats::acf(x, lag.max = bandwidth, type = "covariance",
                                plot = FALSE)$acf)
  h <- seq_len(bandwidth)
  coefficients <- 2 * gamma[-1] * weight(h / bandwidth)
  frequency <- (0:(n %/% 2L)) / n
  power <- gamma[1] + drop(cos(2*pi * outer(frequency, h)) %*% coefficients)
  data.frame(frequency, density = checked_power(power, gamma[1] + sum(abs(coefficients))))
}

parzen_spectrum <- function(x, bandwidth = 50L) {
  lag_window_spectrum(x, bandwidth, parzen_weight)
}

bartlett_spectrum <- function(x, bandwidth = 50L) {
  lag_window_spectrum(x, bandwidth, bartlett_weight)
}

# Keep zeros in linear results. Floor only for finite dB display.
power_db <- function(power) {
  10 * log10(pmax(checked_power(power), .Machine$double.xmin))
}

# A zero-frequency maximum has no finite oscillation period.
spectral_period <- function(frequency) {
  if (frequency == 0) return(NULL)
  1 / frequency
}

# Prepare both display scales from one linear estimate.
spectral_estimate <- function(x, method = "parzen", bandwidth = NULL) {
  if (is.null(bandwidth))
    bandwidth <- switch(method, raw = 0L, daniell = 7L, min(50L, length(x) - 1L))
  estimate <- switch(method,
    raw = raw_periodogram(x),
    daniell = daniell_spectrum(x, bandwidth),
    parzen = parzen_spectrum(x, bandwidth),
    bartlett = bartlett_spectrum(x, bandwidth),
    stop("Unknown spectral estimator."))
  # Report the strongest sampled bin, choosing the lower frequency on ties.
  peak <- estimate$frequency[which.max(estimate$density)]
  list(method = method, bandwidth = bandwidth, peak = peak,
       period = spectral_period(peak),
       frequency = estimate$frequency, linear = estimate$density,
       db = power_db(estimate$density))
}
