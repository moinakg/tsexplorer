# Zero-drift random walk with independent, unit-variance Gaussian increments.
walk_moments <- function(n) {
  t <- seq_len(n)
  # The shock at step k enters the running mean with weight (t-k+1)/t.
  list(mean = 0, variance = t, sd = sqrt(t),
       meanVariance = (t + 1) * (2*t + 1) / (6*t),
       gaussian = dnorm(seq(-4, 4, length.out = 201)))
}

# X_t = Z + epsilon_t with independent standard normal level and noise.
# Averaging over time reduces only the noise contribution.
level_moments <- function(n) {
  list(mean = 0, variance = 2, sd = sqrt(2),
       meanVariance = 1 + 1 / seq_len(n),
       gaussian = dnorm(seq(-4, 4, length.out = 201)) / sqrt(2))
}
