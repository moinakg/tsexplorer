source("model.R")
base <- experiment(1.25, 60, 35)
fresh <- experiment(1.25, 60, 36)
stopifnot(
  isTRUE(all.equal(base$phi, c(.8, -.64))),
  identical(base$trace, experiment(1.25, 60, 35)$trace),
  !identical(base$trace, fresh$trace),
  identical(base$rho, fresh$rho),
  identical(base$theory, fresh$theory),
  length(base$acf) == 31, length(base$estimate) == 250,
  is.null(experiment(1, 60, 35)$trace),
  is.null(experiment(.95, 60, 35)$theory)
)
message("AR(2) checks passed")
