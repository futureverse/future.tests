#' @tags check
#' @tags detritus-files
#' @tags detritus-connections

check <- future.tests::check

message("*** check() ...")

## Validate options
check()
check(.args = c("--debug", "--help"))

## Run checks with plan(sequential)
results <- check(plan = "sequential", session_info = TRUE, debug = TRUE, exit_value = FALSE)
print(results)

## Run checks with plan(sequential) from CLI
## Tests must have all tags, i.e. 'rng' and 'lazy'
results <- check(.args = c("--debug", "--test-timeout=30", "--test-tags=rng,lazy", "--test-plan=sequential"), exit_value = FALSE)
print(results)
stopifnot(
  length(results[[1]]) == length(future.tests::subset_tests(tags = c("rng", "lazy"))),
  length(results[[1]]) >= 2L
)

## Flags --session-info and --debug are respected
out <- utils::capture.output({
  results <- check(.args = c("--session-info", "--debug", "--test-tags=resolve", "--test-plan=sequential"), exit_value = FALSE)
})
stopifnot(
  any(grepl("Session info", out, fixed = TRUE)),
  any(grepl("Total number of errors:", out, fixed = TRUE))
)

## Option 'future.tests.timeout' is not left modified
old <- options(future.tests.timeout = NULL)
utils::capture.output({
  results <- check(plan = "sequential", tags = "resolve", timeout = 60, exit_value = FALSE)
})
stopifnot(is.null(getOption("future.tests.timeout")))
options(old)

## check_plan() runs tests without arguments also when there are no defaults
out <- utils::capture.output({
  results <- future.tests::check_plan(
    list(future.tests::make_test({ cat("RAN\n") }, title = "no args", register = FALSE)),
    defaults = list()
  )
})
stopifnot(
  any(grepl("Number of test steps: 1", out, fixed = TRUE)),
  grepl("RAN", results[[1]][[1]]$output, fixed = TRUE)
)

## A plan whose name contains 'plan' is still wrapped in plan()
res <- tryCatch(
  utils::capture.output(check(plan = "planned::foo", exit_value = FALSE)),
  error = identity
)
expr <- future.tests::test_plans()[[1]][[1]]
stopifnot(is.call(expr), identical(expr[[1]], quote(plan)))

## A plan specified as a statement(s) calling plan() is used as-is
utils::capture.output({
  results <- check(plan = "invisible(1); plan(sequential)", tags = "resolve", exit_value = FALSE)
})
stopifnot(length(results) == 1L)

## The settings banner reports the timeout used, also when not specified
old <- options(future.tests.timeout = NULL)
out <- utils::capture.output({
  results <- check(plan = "sequential", index = 1L, exit_value = FALSE)
})
stopifnot(any(grepl("Timeout *: 30 seconds", out)))
options(future.tests.timeout = 42)
out <- utils::capture.output({
  results <- check(plan = "sequential", index = 1L, exit_value = FALSE)
})
stopifnot(any(grepl("Timeout *: 42 seconds", out)))
options(old)

## The plan is shut down also when there is an error
utils::capture.output({
  res <- tryCatch(
    check(plan = "future::multisession, workers = 2", index = 1L, envir = "not an environment", exit_value = FALSE),
    error = identity
  )
})
print(res)
stopifnot(
  inherits(res, "error"),
  inherits(future::plan("next"), "sequential")
)

## Plan 'plan' is not a valid plan
utils::capture.output({
  res <- tryCatch(check(plan = "plan", index = 1L, exit_value = FALSE), error = identity)
})
print(res)
stopifnot(inherits(res, "error"))

## Tests on preserving R options can be run more than once per R session
## https://github.com/futureverse/future.tests/issues/26
for (kk in 1:2) {
  utils::capture.output({
    results <- check(plan = "sequential", tags = "options", exit_value = FALSE)
  })
  errors <- lapply(results[[1]], FUN = function(steps) {
    lapply(steps, FUN = function(step) step[["error"]])
  })
  errors <- unlist(errors, recursive = FALSE)
  errors <- errors[!vapply(errors, FUN = is.null, FUN.VALUE = NA)]
  print(errors)
  stopifnot(length(results[[1]]) >= 1L, length(errors) == 0L)
}

message("*** check() ... DONE")

## --test-index
stopifnot(identical(future.tests:::parse_index("42"), 42L))
stopifnot(identical(future.tests:::parse_index("2:5,7"), c(2L, 3L, 4L, 5L, 7L)))
results <- check(.args = c("--test-index=1:2,4", "--test-plan=sequential"), exit_value = FALSE)
stopifnot(length(results[[1]]) == 3L)


message("*** check() - unknown --test-* options ...")
for (arg in c("--test-tag=rng", "--test-indx=1", "--test-timeout")) {
  res <- tryCatch({
    check(.args = c("--test-plan=sequential", "--test-index=1", arg), exit_value = FALSE)
  }, error = identity)
  print(res)
  stopifnot(inherits(res, "error"), grepl(arg, conditionMessage(res), fixed = TRUE))
}
## Other command-line options, e.g. those of R itself, are ignored
results <- check(.args = c("--no-echo", "--args", "--cores=2", "--test-plan=sequential", "--test-index=1"), exit_value = FALSE)
stopifnot(length(results) == 1L)
message("*** check() - unknown --test-* options ... DONE")
