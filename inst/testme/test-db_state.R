#' @tags detritus-files

db_state <- future.tests:::db_state
options(future.tests.debug = TRUE)

message("*** db_state() ...")

res <- db_state("list")
str(res)

res <- db_state("reset")
str(res)

stack <- db_state("list")
str(stack)
stopifnot(length(stack) == 1L)

res <- db_state("push", title = "abc")
str(res)

options(foo = 42L)
Sys.setenv(BAR = "3.14")

stack <- db_state("list")
str(stack)
stopifnot(length(stack) == 2L)

res <- db_state("push", title = "def")
str(res)

stack <- db_state("list")
str(stack)
stopifnot(length(stack) == 3L)

res <- db_state("pop")
str(res)

stack <- db_state("list")
str(stack)
stopifnot(length(stack) == 2L)

res <- db_state("pop")
str(res)

stack <- db_state("list")
str(stack)
stopifnot(length(stack) == 1L)

## Popping an empty state stack is an error and leaves the state as-is
envs <- Sys.getenv()
opts <- options()
res <- tryCatch(db_state("pop"), error = identity)
print(res)
stopifnot(
  inherits(res, "error"),
  length(db_state("list")) == 1L,
  identical(Sys.getenv(), envs),
  identical(names(options()), names(opts))
)

## The state is popped also when it cannot be fully undone. Here, an active
## binding that changes value each time it is read cannot be restored
envir <- new.env()
makeActiveBinding("x", local({
  count <- 0L
  function(value) {
    count <<- count + 1L
    count
  }
}), env = envir)
db_state("push", title = "cannot be undone", envir = envir)
stopifnot(length(db_state("list")) == 2L)
res <- tryCatch(db_state("pop"), error = identity)
print(res)
stopifnot(
  inherits(res, "error"),
  length(db_state("list")) == 1L
)

message("*** db_state() ... DONE")

## The future plan can be undone also when it was set by R_FUTURE_PLAN.
## This has to be tested in a fresh R session, where the plan is not yet
## initiated, and with a test that launches a future, which initiates it
## https://github.com/futureverse/future.tests/issues/16
message("*** db_state() - with R_FUTURE_PLAN ...")
script <- tempfile(fileext = ".R")
writeLines(c(
  sprintf(".libPaths(%s)", paste(deparse(.libPaths()), collapse = " ")),
  "t <- future.tests::make_test({ future::value(future::future(42)) }, title = 'dummy', register = FALSE)",
  "res <- future.tests::run_tests(list(t))",
  "stopifnot(",
  "  identical(res[[1]]$value, 42),",
  "  inherits(future::plan('next'), Sys.getenv('R_FUTURE_PLAN'))",
  ")"
), con = script)
rscript <- file.path(R.home("bin"), "Rscript")
oplan_env <- Sys.getenv("R_FUTURE_PLAN", NA_character_)
for (strategy in c("sequential", "multisession")) {
  message("- R_FUTURE_PLAN=", strategy)
  Sys.setenv(R_FUTURE_PLAN = strategy)
  status <- system2(rscript, args = shQuote(script))
  stopifnot(status == 0L)
}
if (is.na(oplan_env)) {
  Sys.unsetenv("R_FUTURE_PLAN")
} else {
  Sys.setenv(R_FUTURE_PLAN = oplan_env)
}
file.remove(script)
message("*** db_state() - with R_FUTURE_PLAN ... DONE")
