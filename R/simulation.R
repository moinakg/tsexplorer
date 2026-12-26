# Anchor the retained shocks and Z at their original offsets, even for a
# shorter burn-in. Extra draws run backwards from the start of that history
# so all simulations for a seed and length share the same recent past.
paired_inputs <- function(seed, n, burn) {
  ar_count(seed)
  ar_count(n, 1)
  ar_count(burn)
  previous <- get0(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  on.exit({
    if (is.null(previous)) rm(".Random.seed", envir = .GlobalEnv)
    else assign(".Random.seed", previous, envir = .GlobalEnv)
  })
  set.seed(seed)
  history <- rnorm(1500)
  shocks <- rnorm(n)
  z <- rnorm(1)
  if (burn > length(history)) {
    history <- c(rev(rnorm(burn - length(history))), history)
  } else {
    history <- tail(history, burn)
  }
  list(history = history, shocks = shocks, z = z)
}

# Allow more decay time for slow modes and polynomial transients from
# repeated factors. This is a heuristic, with an explicit resource limit.
ar_burn_in <- function(roots) {
  if (!length(roots)) return(1500L)
  slowest <- min(log(Mod(roots)))
  burn <- max(1500, ceiling((18 + 4 * (length(roots) - 1)) / slowest))
  if (burn > 2e6) stop("Automatic burn-in exceeds two million steps")
  burn
}

# AR-specific scaling and filtering leave both comparison paths unchanged.
simulate_paths <- function(seed, phi, n = 500L, burn = NULL, innovation_variance = 1) {
  roots <- ar_stationary_roots(phi)
  ar_check_variance(innovation_variance)
  if (is.null(burn)) burn <- ar_burn_in(roots)
  inputs <- paired_inputs(seed, n, burn)
  innovations <- c(inputs$history, inputs$shocks) * sqrt(innovation_variance)
  series <- stats::filter(innovations, phi, method = "recursive")
  ar <- tail(as.numeric(series), n)
  if (any(!is.finite(ar))) stop("Nonfinite AR simulation")
  list(ar = ar, walk = cumsum(inputs$shocks),
       level = list(z = inputs$z, values = inputs$z + inputs$shocks))
}
