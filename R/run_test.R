#' Run a Test
#'
#' @param test A Test.
#'
#' @param envir The environment where tests are run.
#'
#' @param local Should tests be evaluated in a local environment or not.
#'
#' @param args Arguments used in this test.
#'
#' @param defaults (optional) Named list with default argument values.
#'
#' @param output If TRUE, standard output is captured, otherwise not.
#'
#' @param timeout Maximum time allowed for evaluation before a timeout error is produced.
#'
#' @return Value of test expression and benchmark information.
#'
#' @importFrom future resetWorkers plan
#' @export
run_test <- function(test, envir = parent.frame(), local = TRUE, args = list(), defaults = list(), output = "stdout+stderr", timeout = getOption("future.tests.timeout", 30)) {
  stopifnot(inherits(test, "Test"))
  stopifnot(is.logical(local), length(local) == 1L, !is.na(local))
  if (length(args) > 0) stopifnot(is.list(args), !is.null(names(args)))
  if (length(defaults) > 0) stopifnot(is.list(defaults), !is.null(names(defaults)))
  stopifnot(is.numeric(timeout), length(timeout) == 1L, timeout > 0)

  if (local) {
    envir <- new.env(parent = envir)
  } else {
    ## Record test-argument variables that will be overwritten in 'envir',
    ## so that they can be restored, or removed, on exit
    arg_vars <- unique(c(character(0L), names(defaults), names(args)))
    existed <- vapply(arg_vars, FUN = exists, envir = envir, inherits = FALSE, FUN.VALUE = NA)
    old_vars <- mget(arg_vars[existed], envir = envir, inherits = FALSE)
  }

  ## Pop test state, if pushed, and undo test-argument variables on exit.
  ## The latter must be done after popping the test state, because that
  ## restores the variables to what they were when the state was pushed
  pushed <- FALSE
  on.exit({
    if (pushed) pop_state()
    if (!local) {
      rm(list = arg_vars[!existed], envir = envir, inherits = FALSE)
      for (name in names(old_vars)) assign(name, old_vars[[name]], envir = envir)
    }
  })

  for (name in names(defaults)) assign(name, defaults[[name]], envir = envir)
  for (name in names(args)) assign(name, args[[name]], envir = envir)

  specified <- c(names(defaults), names(args))
  arg_names <- unique(c(names(test$args), names(defaults)))
  ## Record arguments used
  if (length(arg_names) > 0L) {
    ## Unless specified via 'args' or 'defaults', ignore functions that happen
    ## to have the same name as the argument, e.g. base::stdout(), which would
    ## otherwise be picked up
    missing <- !vapply(arg_names, FUN = function(name) {
      if (name %in% specified) return(TRUE)
      exists(name, envir = envir, inherits = TRUE) &&
        !is.function(get(name, envir = envir, inherits = TRUE))
    }, FUN.VALUE = NA)
    if (any(missing)) {
      names <- arg_names[missing]
      stop(sprintf("Cannot run test %s. One or more of the required arguments do not exist: %s", sQuote(test$title), paste(sQuote(names), collapse = ", ")))
    }
    args <- mget(arg_names, envir = envir, inherits = TRUE)
  } else {
    args <- NULL
  }

  ## Does the test support the test arguments?
  if (length(args) > 0 && length(test$args) > 0) {
    for (name in names(test$args)) {
      if (!is_supported_arg(args[[name]], test$args[[name]])) {
        return(structure(list(test = test, args = args), class = "TestResult"))
      }	
    }
  }

  ## Push test state, which includes setting the future strategy
  push_state(title = test$title, envir = envir)

  ## The test state is popped on exit (see above), which includes resetting
  ## the future strategy, which in turn will shut down the future backend
  ## used during test
  pushed <- TRUE

  if (test$reset_workers) {
    resetWorkers(plan())
  }

  res <- evaluate_expr(test$expr, envir = envir, local = FALSE, output = output, timeout = timeout)

  structure(c(list(
    test     = test,
    local    = local,
    args     = args,
    defaults = defaults),
    res
  ), class = "TestResult")
}


## Is an argument value among the values declared by the test?
## Functions need special care, because they are not supported by %in%
is_supported_arg <- function(value, values) {
  if (!is.function(value)) return(value %in% values)
  if (is.function(values)) values <- list(values)
  any(vapply(values, FUN = identical, value, FUN.VALUE = NA))
}
