# Finite causal AR processes. The roots are zeros of 1 - sum(phi[k] B^k).
# Their reciprocals are the decay multipliers, not the plotted coordinates.
source("R/simulation.R", local = TRUE)
source("R/root_factors.R", local = TRUE)

ar_real_vector <- function(x) {
  if (!is.numeric(x) || !is.null(dim(x)) || !length(x) || any(!is.finite(x)))
    stop("Expected a nonempty vector of finite real numbers")
}

ar_count <- function(x, minimum = 0) {
  ar_real_vector(x)
  if (length(x) != 1L || x < minimum || x > .Machine$integer.max || x != floor(x))
    stop("Invalid integer argument")
}

ar_check_variance <- function(x) {
  ar_real_vector(x)
  if (length(x) != 1L || x <= 0) stop("Innovation variance must be positive")
}

# Return one classification per root. The closed tolerance band is a boundary.
ar_root_position <- function(roots, tolerance = 1e-8) {
  ar_real_vector(tolerance)
  if (length(tolerance) != 1L || tolerance < 0) stop("Invalid root tolerance")
  if (!(is.numeric(roots) || is.complex(roots)) || !is.null(dim(roots)) ||
      !length(roots) || any(!is.finite(Mod(roots))) || any(roots == 0))
    stop("Expected finite nonzero lag roots")
  r <- Mod(roots)
  ifelse(r > 1 + tolerance, "outside", ifelse(r < 1 - tolerance, "inside", "boundary"))
}

# A single logical value for the whole set, including repeated roots.
ar_stationary <- function(roots, tolerance = 1e-8) {
  all(ar_root_position(roots, tolerance) == "outside")
}

# Use the original polar parameters directly when they are available.
ar_pair_coefficients <- function(radius, theta) {
  c(2 * cos(theta) / radius, -1 / radius^2)
}

ar_multiply <- function(polynomial, factor) {
  product <- numeric(length(polynomial) + length(factor) - 1L)
  for (k in seq_along(factor)) {
    index <- seq_along(polynomial) + k - 1L
    product[index] <- product[index] + polynomial * factor[k]
  }
  if (any(!is.finite(product)) || tail(product, 1) == 0)
    stop("Polynomial coefficients exceed numerical range")
  product
}

# Return the real recursion coefficients in increasing lag order. Pair complex
# roots before multiplication so rounding cannot leave imaginary coefficients.
ar_coefficients <- function(roots) {
  ar_root_position(roots)
  polynomial <- 1
  while (length(roots)) {
    z <- roots[1]
    roots <- roots[-1]
    if (Im(z) == 0) {
      factor <- c(1, -1 / Re(z))
    } else {
      distances <- Mod(roots - Conj(z))
      j <- which.min(distances)
      if (!length(j) || distances[j] > 1e-12 * Mod(z) || sign(Im(roots[j])) == sign(Im(z)))
        stop("Complex roots must occur in conjugate pairs")
      roots <- roots[-j]
      factor <- c(1, -ar_pair_coefficients(Mod(z), Arg(z)))
    }
    polynomial <- ar_multiply(polynomial, factor)
  }
  -polynomial[-1]
}

# Finite lag roots, counted with multiplicity. Numerical recovery may split
# repeated roots. Classify supplied geometry directly in the editor.
ar_roots <- function(phi) {
  ar_real_vector(phi)
  # polyroot omits trailing zero lags. Compare at the same effective order.
  if (!any(phi != 0)) return(complex())
  p <- max(which(phi != 0))
  phi <- phi[seq_len(p)]
  roots <- polyroot(c(1, -phi))
  reconstructs <- function(z) {
    error <- max(abs(ar_coefficients(z) - phi))
    error <= 1e-10 * max(1, abs(phi))
  }
  # Remove roundoff on real roots and reconcile tiny conjugacy mismatches
  # from polyroot, especially when a pair occurs twice.
  real <- abs(Im(roots)) <= 1e-12 * Mod(roots)
  roots[real] <- Re(roots[real])
  lower <- which(Im(roots) < 0)
  for (i in which(Im(roots) > 0)) {
    distances <- Mod(roots[lower] - Conj(roots[i]))
    k <- which.min(distances)
    if (!length(k) || distances[k] > 1e-6 * Mod(roots[i])) break
    j <- lower[k]
    roots[i] <- (roots[i] + Conj(roots[j])) / 2
    roots[j] <- Conj(roots[i])
    lower <- lower[-k]
  }
  if (!length(lower) && sum(Im(roots) > 0) == sum(Im(roots) < 0) &&
      reconstructs(roots)) return(roots)

  # Repeated real factors can split asymmetrically in polyroot. A real
  # companion matrix returns real eigenvalues or exact conjugate pairs.
  # Its eigenvalues are the reciprocal lag roots.
  companion <- rbind(phi, diag(p)[-p, , drop = FALSE])
  roots <- 1 / eigen(companion, only.values = TRUE)$values
  if (!reconstructs(roots)) stop("Recovered roots do not reproduce AR coefficients")
  as.complex(roots)
}

ar_stationary_roots <- function(phi) {
  roots <- ar_roots(phi)
  if (length(roots) && !ar_stationary(roots)) stop("Stationary AR coefficients required")
  roots
}

# Only factor_model constructs this class from external inputs. Coefficient
# callers retain the standalone recovery and stationarity checks.
ar_inputs <- function(phi, innovation_variance = 1) {
  if (inherits(phi, "ar_factor_model")) {
    if (!phi$stationary) stop("Stationary AR factors required")
    return(phi)
  }
  ar_check_variance(innovation_variance)
  list(phi = phi, roots = ar_stationary_roots(phi), innovation_variance = innovation_variance)
}

# Scalar unconditional variance. Each row k subtracts phi[j] at lag |k-j|.
ar_variance <- function(phi, innovation_variance = 1) {
  model <- ar_inputs(phi, innovation_variance)
  phi <- model$phi
  innovation_variance <- model$innovation_variance
  p <- length(phi)
  equations <- diag(p + 1L)
  for (j in seq_len(p)) {
    index <- cbind(seq_len(p + 1L), 1L + abs(0:p - j))
    equations[index] <- equations[index] - phi[j]
  }
  condition <- rcond(equations)
  if (!is.finite(condition) || condition < 1e-12) stop("Ill-conditioned Yule-Walker system")
  gamma <- solve(equations, c(innovation_variance, numeric(p)))
  if (any(!is.finite(gamma)) || gamma[1] <= 0) stop("Invalid stationary covariance")
  gamma[1]
}

# Numeric correlations for lags zero through lag_max inclusive.
ar_acf <- function(phi, lag_max = 30) {
  phi <- ar_inputs(phi)$phi
  ar_count(lag_max)
  if (!lag_max) return(1)
  rho <- unname(stats::ARMAacf(ar = phi, lag.max = lag_max))
  if (any(!is.finite(rho))) stop("Invalid autocorrelations")
  rho
}

# Evaluate the denominator by Horner's rule. Validate the model once per
# frequency grid or peak search, rather than at each optimization step.
ar_power <- function(phi, frequency, innovation_variance) {
  z <- exp(-2i * pi * frequency)
  value <- 0
  for (a in rev(phi)) value <- (value + a) * z
  power <- innovation_variance / Mod(1 - value)^2
  if (any(!is.finite(power))) stop("Spectral density exceeds numerical range")
  power
}

# Linear two-sided density at each frequency in cycles per observation.
ar_density <- function(phi, frequency, innovation_variance = 1) {
  model <- ar_inputs(phi, innovation_variance)
  phi <- model$phi
  innovation_variance <- model$innovation_variance
  ar_real_vector(frequency)
  ar_power(phi, frequency, innovation_variance)
}

# Ordered local maxima on [0, 0.5]. A flat spectrum has no isolated peaks.
# A grid step of 1/32768 may miss sub-grid modes. Merge within 1e-8 cycles.
ar_spectral_peaks <- function(phi, innovation_variance = 1) {
  model <- ar_inputs(phi, innovation_variance)
  phi <- model$phi
  innovation_variance <- model$innovation_variance
  power <- function(f) ar_power(phi, f, innovation_variance)
  # Maximize -|Phi|^2. Its nonconstant cosine terms have coefficients
  # -2*c[k]. Evaluate changes by the cosine difference identity so a large
  # constant term cannot hide the slope of a nearly flat spectrum.
  polynomial <- c(1, -phi)
  lags <- seq_along(phi)
  weights <- vapply(lags, function(k) {
    sum(head(polynomial, -k) * tail(polynomial, -k))
  }, numeric(1))
  gain <- function(from, to) {
    change <- 0
    for (k in lags) {
      change <- change + weights[k] * sin(pi*k*(from + to)) * sin(pi*k*(to - from))
    }
    change  # proportional to |Phi(from)|^2 - |Phi(to)|^2
  }

  grid <- (0:16384) / 32768
  steps <- gain(head(grid, -1L), tail(grid, -1L))
  # Ignore unresolved steps. A plateau counts once, only between a rise
  # and a fall. The first and last resolved steps classify the endpoints.
  resolved <- which(abs(steps) > 64 * .Machine$double.eps * sum(abs(weights)))
  direction <- sign(steps[resolved])
  turns <- which(diff(direction) < 0)
  peaks <- vapply(turns, function(i) {
    lo <- grid[resolved[i]]
    hi <- grid[resolved[i+1] + 1L]
    optimize(function(f) gain(lo, f), c(lo, hi), maximum = TRUE, tol = 1e-12)$maximum
  }, numeric(1))
  if (length(direction) && direction[1] < 0) peaks <- c(0, peaks)
  if (length(direction) && tail(direction, 1L) > 0) peaks <- c(peaks, 0.5)
  if (length(peaks)) peaks <- peaks[c(TRUE, diff(peaks) > 1e-8)]
  data.frame(frequency = peaks, period = ifelse(peaks == 0, NA_real_, 1 / peaks),
             density = power(peaks))
}

# Return n observations only. The paired lesson uses the same simulator.
ar_simulate <- function(phi, n = 500, seed, innovation_variance = 1, burn_in = NULL) {
  simulate_paths(seed, phi, n, burn = burn_in, innovation_variance = innovation_variance)$ar
}
