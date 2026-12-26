# Transport limits for the teaching page. The finite AR engine has no editor cap.
request_revision <- function(m) {
  revision <- if (is.list(m)) m[["revision"]]
  if (finite_number(revision)) revision else NULL
}

validate_request <- function(m) {
  rev <- request_revision(m)
  if (is.null(rev) || rev != floor(rev) || rev < 1 || rev > 1e9)
    stop("The request ID is invalid. Please retry.")
  if (anyDuplicated(names(m))) stop("The request has duplicate fields.")
  method <- m[["method"]]
  width <- m[["width"]]
  if (!is.character(method) || length(method) != 1L || is.na(method) ||
      !finite_number(width) || !switch(method, raw = width == 0,
        daniell = width %in% seq(1, 51, 2), parzen = , bartlett = width %in% 5:200, FALSE))
    stop("Check the spectral estimator and its smoothing setting.")
}

request_model <- function(m) {
  validate_request(m)
  seed <- m[["seed"]]
  count <- m[["count"]]
  if (!finite_number(seed) || seed != floor(seed) || seed < 1 || seed > 1e8)
    stop("Choose a whole-number seed between 1 and 100000000.")
  if (!finite_number(count) || !count %in% c(1,10,50) || count > seed)
    stop("Request 1, 10 or 50 paths with positive seeds.")
  if (!finite_number(m[["n"]]) || m$n != 500) stop("This lesson uses 500 observations.")
  factors <- m[["factors"]]
  if (length(factors) > 4L) stop("This explorer supports up to four roots.")
  model <- factor_model(factors, m[["innovation_variance"]])
  if (model$order > 4L) stop("This explorer supports up to four roots.")
  for (f in model$factors) {
    magnitude <- if (f$type == "real") abs(f$root) else f$radius
    if (magnitude < .8 || magnitude > 1.8) stop("Root magnitudes must be between 0.8 and 1.8.")
    if (f$type == "complex_pair" && (f$angle_degrees < 15 || f$angle_degrees > 165))
      stop("Choose an angle from 15 to 165 degrees.")
  }
  model
}

request_failure <- function(m, category, message) {
  list(revision = request_revision(m), category = category, message = message)
}

model_response <- function(m) {
  model <- tryCatch(request_model(m), error = identity)
  if (inherits(model, "error"))
    return(request_failure(m, "validation", conditionMessage(model)))
  tryCatch({
    data <- model_experiment(model, as.integer(m$seed), as.integer(m$count),
                             m$method, m$width, as.integer(m$n))
    data$revision <- m$revision
    data
  }, error = function(e) {
    c(request_failure(m, "numerical",
      "The calculations are unreliable for these roots. Try moving them farther from the unit circle."),
      model_geometry(model))
  })
}

spectral_response <- function(edit, saved) {
  error <- tryCatch({validate_request(edit); NULL}, error = identity)
  if (!is.null(error)) return(request_failure(edit, "validation", conditionMessage(error)))
  if (is.null(saved$trace) || saved$revision != edit$revision)
    return(request_failure(edit, "stale", "Choose a valid model before estimating the spectrum."))
  tryCatch(list(revision = saved$revision, method = edit$method, width = edit$width,
                spectrum = spectral_estimate(saved$trace, edit$method, edit$width)),
           error = function(e) request_failure(edit, "numerical",
             "This estimate is unavailable. Try another window or smoothing setting."))
}
