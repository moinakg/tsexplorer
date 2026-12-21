# Roots of 1 - phi1*z - phi2*z^2, expressed in polar coordinates.
experiment <- function(radius, angle, seed) {
  theta <- angle * pi / 180
  phi <- c(2 * cos(theta) / radius, -1 / radius^2)
  root <- radius * exp(1i * theta)
  result <- list(radius = radius, angle = angle, seed = seed, phi = phi,
                 rootReal = Re(root), rootImag = Im(root),
                 reciprocal = 1 / radius, frequency = theta / (2 * pi))
  if (radius <= 1) return(result)

  # Keep innovations identical across parameter edits, even near the boundary.
  n <- 500L
  burn <- 1500L
  set.seed(seed)
  series <- tail(as.numeric(filter(rnorm(n + burn), phi, method = "recursive")), n)
  result$trace <- series
  result$acf <- as.numeric(acf(series, lag.max = 30, plot = FALSE)$acf)
  result$rho <- unname(ARMAacf(ar = phi, lag.max = 30))

  # Two-sided density per cycle/sample, displayed on the positive half.
  freq <- (0:500) / 1000
  z <- exp(-2i * pi * freq)
  result$theory <- -20 * log10(Mod(1 - phi[1] * z - phi[2] * z^2))
  power <- Mod(fft(series - mean(series))[2:251])^2 / n
  result$estimate <- vapply(seq_along(power), function(k) {
    10 * log10(mean(power[max(1, k - 3):min(length(power), k + 3)]))
  }, numeric(1))
  result
}
