# All three processes receive the same retained Gaussian shocks. Only the
# AR(2) filter sees the burn-in. The walk starts at zero just before t = 1.
simulate_paths <- function(seed, phi, n = 500L, burn = 1500L) {
  set.seed(seed)
  shocks <- rnorm(n + burn)
  # Draw the independent level last to preserve existing seeded paths.
  z <- rnorm(1)
  list(ar = tail(as.numeric(stats::filter(shocks, phi, method = "recursive")), n),
       walk = cumsum(tail(shocks, n)),
       level = list(z = z, values = z + tail(shocks, n)))
}
