source("model.R")
base <- experiment(1.25, 60, 35)
fresh <- experiment(1.25, 60, 36)
near <- experiment(1.05, 60, 35)
root <- complex(real = base$rootReal, imaginary = base$rootImag)
stopifnot(
  abs(1 - base$phi[1] * root - base$phi[2] * root^2) < 1e-12,
  base$rootImag > 0, base$reciprocal == .8, near$reciprocal == 1 / 1.05,
  abs(base$frequency - 1/6) < 1e-12, near$frequency == base$frequency,
  experiment(1, 30, 35)$reciprocal == 1,
  isTRUE(all.equal(base$phi, c(.8, -.64))),
  length(base$trace) == 500, all(is.finite(base$trace)),
  identical(base$trace, experiment(1.25, 60, 35)$trace),
  !identical(base$trace, fresh$trace),
  identical(base$rho, fresh$rho),
  identical(base$theory, fresh$theory),
  length(base$acf) == 31, length(base$estimate) == 250,
  is.null(experiment(1, 60, 35)$trace),
  is.null(experiment(.95, 60, 35)$theory)
)
message("AR(2) checks passed")
