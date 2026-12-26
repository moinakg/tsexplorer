# A model describes the polynomial. Seeds, sample lengths and request IDs
# belong to an experiment and do not affect the identity of a factor.
pair_factor <- function(radius, angle_degrees, id = "A") {
  list(id = id, type = "complex_pair", radius = radius, angle_degrees = angle_degrees)
}

finite_number <- function(x) {
  is.numeric(x) && is.null(dim(x)) && length(x) == 1L && is.finite(x)
}

factor_model <- function(factors, innovation_variance = 1) {
  if (!is.list(factors) || !length(factors)) stop("Supply at least one root factor.")
  if (!finite_number(innovation_variance) || innovation_variance <= 0)
    stop("Innovation variance must be a positive number.")

  ids <- character(length(factors))
  roots <- complex()
  terms <- vector("list", length(factors))
  magnitude <- angle_key <- numeric(length(factors))
  for (i in seq_along(factors)) {
    f <- factors[[i]]
    if (!is.list(f) || anyDuplicated(names(f))) stop("Each factor needs distinct named fields.")
    id <- f[["id"]]
    if (!is.character(id) || length(id) != 1L || is.na(id) || !nzchar(trimws(id)))
      stop("Each factor needs a nonempty text ID.")
    ids[i] <- id
    if (identical(f[["type"]], "real")) {
      r <- f[["root"]]
      if (!finite_number(r) || r == 0) stop("A real root must be a finite nonzero number.")
      roots <- c(roots, r)
      terms[[i]] <- c(1, -1/r)
      magnitude[i] <- abs(r)
      angle_key[i] <- if (r < 0) 180 else 0
      factors[[i]] <- list(id = id, type = "real", root = r)
    } else if (identical(f[["type"]], "complex_pair")) {
      r <- f[["radius"]]
      angle <- f[["angle_degrees"]]
      if (!finite_number(r) || r <= 0) stop("A pair needs a positive radius.")
      if (!finite_number(angle) || angle <= 0 || angle >= 180)
        stop("A pair needs an angle between 0 and 180 degrees, excluding the endpoints.")
      theta <- angle * pi / 180
      z <- r * exp(1i * theta)
      roots <- c(roots, z, Conj(z))
      terms[[i]] <- c(1, -ar_pair_coefficients(r, theta))
      magnitude[i] <- r
      angle_key[i] <- angle
      factors[[i]] <- pair_factor(r, angle, id)
    } else stop("Choose a real root or a complex conjugate pair.")
  }
  if (anyDuplicated(ids)) stop("Give each factor a different ID.")
  # Multiply a sorted copy only. Equal-magnitude opposite real roots stay
  # adjacent so cancellation is reproducible even for tied spectral peaks.
  canonical <- order(lengths(terms), magnitude, angle_key, method = "radix")
  polynomial <- Reduce(ar_multiply, terms[canonical], init = 1)
  positions <- ar_root_position(roots)
  structure(list(factors = unname(factors), roots = roots, phi = -polynomial[-1],
                 order = length(roots), positions = positions,
                 stationary = all(positions == "outside"),
                 innovation_variance = innovation_variance), class = "ar_factor_model")
}
